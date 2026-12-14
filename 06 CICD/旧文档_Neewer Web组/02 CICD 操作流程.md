# CICD 操作流程

本文旨在 WindowsServer 部署 .NET 项目，采用 Jenkins 部署 CICD 自动化（部署 IIS站点 + Service服务）



**手动部署 VS 自动化部署**

- 旧方案：手动操作费时费力（需手动打包，跑 sql 脚本、操作远程发布等）、多项目部署易混淆出错；
- 新方案：一键部署、减少人工、减少出错、可自动回滚、可自动跑 sql 脚本、报错可在控制台查看；



**简单展示**

按照下文后续编写的 Jenkins 流水线脚本配置，可实现如下自动化：

1、可选操作类型：**deploy、rollback**（若选回滚，输入**回滚构建号**。Jenkins 流水线每次触发会有唯一构建号）

2、可选 sql 脚本：若有 sql 需运行，输入对应的 sql 脚本名称即可（已配置在指定目录上下文查询 sql文件）

<img src="assets\2-1.png">

3、如果选了 **deploy** 类型：

- 正常执行基本流水线（跳过回滚操作），编译打包后推送文件到目标服务器进行部署

<img src="assets\2-2.png">



4、如果选了 **rollback** 类型：

- 根据回滚构建号，从 PublishBak 目录（后续会定义）中找到对应的打包文件进行回滚部署

<img src="assets\2-3.png">



# 1、基础环境

| 系统                       | IP            | 应用场景               |
| -------------------------- | ------------- | ---------------------- |
| GitLab（CentOS）           | 192.168.2.105 | 代码仓库               |
| Jenkins（Windows Server）  | 192.168.2.106 | CICD 自动化工具        |
| 发布测试（Windows Server） | 192.168.2.247 | 目标服务器（测试发布） |



## 1. GitLab 服务器

作为 开发上传代码仓库 和 Jenkins 下拉代码仓库用



## 2. Jenkins 服务器

使用 Windows Server 作为 Jenkins 服务器 部署 .NET 项目。所有打包流程都在 Jenkins 中构建、打包

然后再由 Jenkins 推送打包文件到目标服务器去解压缩、运行、发布

> .NET Core 项目依赖 Windows Server 环境，所以需采用 Jenkins 的 Windows Server 版本才行



## 3. 目标服务器

使用 Windows Server 作为 目标服务器 运行 IIS 服务、service 服务等



# 2、运行前准备

## 1. Jenkins 服务器

**a. 安装打包工具**

需安装 .NET 项目 相关构建应用工具，如下：

- Git
- .NET SDK
- Visual Studio 2026（比2022更稳定）
- 7-zip 打包工具



**b. Jenkins 配置**

1、Jenkins 服务切换成 admin 用户运行（避免因默认 system 用户没有权限等报错问题）；

2、安装 **Jenkins 基本插件**（Git Parameter、Publish Over SSH）；

3、全局配置 **publish over ssh** 的目标服务器目标地址写法为：/C:/PublishBak（确保目标服务器存在该目录。Jenkins 会将需要打包的文件推送到目标服务的这个目录下，可自定义）、配置 目标服务器 ssh密钥/密码； 

4、编辑  Jenkins.xml 文件，添加 `-Dfile.encoding=UTF-8` 到 40行 `<arguments>-Xrs -Xmx256m...` 中（解决控制台乱码问题），后续要运行的 bat 脚本也设置成 utf-8 格式；

5、配置 **数据库 登录密钥**（在 Jenkins Dashboard > Manage Jenkins > Security > [Credentials > 添加凭据 ）；

6、配置 **GitLab ssh密钥**（在 Jenkins Dashboard > Manage Jenkins > Security > [Credentials > 添加凭据 ）；

<img src="assets\2-4.png">



**c. 其他配置**

1、默认 vs2026 自带nuget，不用额外下载，只需配置 nuget.config 文件，添加内部 nuget 源；

2、安装 sqlcmd 工具（Jenkins 服务器本地运行 sql 脚本用。选择 ODBC 版本即可）；

链接：https://learn.microsoft.com/en-us/sql/tools/sqlcmd/sqlcmd-download-install



## 2. 目标服务器

1、安装 7-zip 打包工具；

2、安装 IIS服务（提前部署相关应用的应用程序池模式：**v4.0**、**无托管模式**）；

3、安装 SSH Server：用于与 Jenkins 进行传输文件；

```bash
# 下载地址：https://github.com/PowerShell/Win32-OpenSSH/releases
# 使用 powershell 执行如下命令
cd 'C:\Program Files\OpenSSH-Win64'
powershell.exe -ExecutionPolicy Bypass -File install-sshd.ps1

# 启动服务
net start sshd

# 验证规则是否添加成功
netsh advfirewall firewall show rule name="OpenSSH Server (sshd)"

# 编辑 C:\ProgramData\ssh\sshd_config
# 修改：Port 22033（自定义。最好不用原生的22端口）

# 删除旧规则
netsh advfirewall firewall delete rule name="OpenSSH Server (sshd)"

# 添加新规则
netsh advfirewall firewall add rule name="OpenSSH Server (sshd)" dir=in action=allow protocol=TCP localport=22033

# 重启服务
net stop sshd
net start sshd

# 开机自启
sc.exe config sshd start= auto

# 查看服务状态
sc query sshd

# 查看端口监听
netstat -an | findstr 22033
```



# 3、IIS 站点自动化部署

像 代码编译构建、打包、远程部署服务、运行sql语句，都可以配置自动化进行操作。操作如下：

以 **P1_Web** 项目举例



提醒：

首次运行自动化前，需在 vs 中手动执行 **“生成 + 发布”** 操作

发布自动生成 `<项目名称>\Properties\PublishProfiles\FolderProfile.pubxml` 文件

之后只需正常跑自动化即可（自动更新依赖包、执行编译发布、打包、推送到目标服务器、远程部署等）

> ps：提前在 IIS 站点部署相关应用的应用程序池模式：v4.0



## 1. 流程

### a. 项目目录

Jenkins 服务器 

```bash
C:\
├── GitAPP/						# 存放从gitlab中下拉的项目源码
├── Scripts/					# 项目编译构建脚本
├── Publish/					# 构建后存放发布目录（删configs目录、打压缩包用）
├── ProgramData
│   └── Jenkins
│    	└── .jenkins
│    		└── workspace		# Jenkins流水线目录（Jenkins自身存放一份zip压缩包，回滚用）
└── run_sql.ps1					# 运行sql语句脚本
```



目标服务器

```bash
C:\
├── PublishBak/					# 接收远程zip包目录（回滚用。会根据Jenkins的构建号进行回滚）
├── Web/						# 部署iis站点目录
└── deploy_iis.ps1				# 执行iis站点部署脚本（接收Jenkins传递的参数）
```



### b. 流程介绍

<img src="assets\2-5.png">

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 执行==编译脚本==：拉取 release分支、清理旧发布目录、安装依赖包、编译、发布到指定目录；
   2. 找到发布目录：删除 configs 目录、将该目录文件打包成 **zip包**；
   3. 将打包好的 **zip包** 推送到目标服务器指定目录下（前面 Jenkins 配置全局变量 **publish over ssh**）；
   4. 远程执行 ==iis 站点部署脚本==：停止已有站点&应用池、解压缩 **zip包**、重启站点服务、curl验证站点访问；
   5. ==执行SQL脚本==（若开头的 sql脚本 中选择了 **yes**，并指定具体 **sql脚本名称**。那么会执行 sql 脚本操作）；
3. 如果选择了回滚。Jenkins 只执行上面的第 4 步（先在远程服务器上找到指定构建号 **zip包**，再部署站点）；



## 2. 完整流水线代码

~~~groovy
// P1_Web
pipeline {
    agent any
	
	parameters {
		choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
        choice(
            name: 'RunSQL',
            choices: ['no', 'yes'],
            description: '是否执行SQL脚本'
        )
        string(
            name: 'SQLNames',
            defaultValue: '',
            description: '输入要运行的sql脚本名称（多个用逗号分隔，例如：abc.sql,efg.sql。还可以传递子目录，例如：2026-01-01 abc/1.sql,2026-01-01 abc/2.sql）'
        )
    }
    
    environment {
		// 站点配置
		SITE_NAME = "FAP1"
		IIS_SERVER = "192.168.2.247"
		IIS_SCRIPT = "C:\\deploy_iis.ps1"
		IIS_DIR = "C:\\Websites\\${SITE_NAME}"
		IIS_PORT = "8040"
		IIS_CHECK_URL = "http://${IIS_SERVER}:${IIS_PORT}"
		
		// 构建与发布配置
        SCRIPT = "C:\\Scripts\\P1\\build_P1_Web.bat"
        SOURCE_DIR = "C:\\Publish\\P1\\P1_Web_release"
		SEVENZIP_PATH = "C:\\Program Files\\7-Zip\\7z.exe"
        ZIP_NAME = "${SITE_NAME}_${BUILD_NUMBER}.7z"
        WORKSPACE_ZIP = "${WORKSPACE}\\${ZIP_NAME}"

		// SQL配置
		SQL_SCRIPT_PATH = "C:\\GitAPP\\FAP1\\doc\\SQL脚本"
        SQL_SERVER = "192.168.2.244"
        SQL_DATABASE = "fap1"
        SQL_USER = "sa"
		SQL_CRED = "2.244_db"						// 在Jenkins配置数据库连接密钥
		SQL_SCRIPT = "C:\\run_sql.ps1"
    }
    
    stages {
		stage('1. 拉取代码并构建') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "执行构建脚本：${SCRIPT}"
                    def batResult = bat(script: "${SCRIPT}", returnStatus: true)
                    if (batResult != 0) { error("构建失败，状态码：${batResult}") }
                    echo "✅ 构建完成"
					
					// 检查目录是否为空、大小是否 >= 1MB
					def check = powershell(script: """
						\$dir = '${env.SOURCE_DIR}'
						
						# 获取所有文件
						\$files = Get-ChildItem \$dir -Recurse -File
						# 无文件 → 失败
						if (\$files.Count -eq 0) { exit 1 }
    
						# 大小 <1MB → 失败
						\$size = (\$files | Measure-Object Length -Sum).Sum
						if (\$size -lt 1MB) { exit 1 }
					""", returnStatus: true)
					if (check != 0) {
						error("❌ 发布目录无效：目录为空/小于1MB")
					}
				}
			}
        }
        
        stage('2. 打包成ZIP') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "删除目录：${SOURCE_DIR}\\Configs"
                    bat(script: "rd /s /q \"${SOURCE_DIR}\\Configs\"", returnStatus: true)
                    
					echo "打包目录：${SOURCE_DIR} → ${WORKSPACE_ZIP}"
                    bat """
                        \"${env.SEVENZIP_PATH}\" a -t7z \"${env.WORKSPACE_ZIP}\" \"${env.SOURCE_DIR}\\*\" -mx=5 -mmt
                    """
                    if (!fileExists(WORKSPACE_ZIP)) { error("ZIP打包失败：${WORKSPACE_ZIP}不存在") }
                    
					// 显示文件大小
                    def archiveSize = bat(script: "powershell -Command \"(Get-Item '${env.WORKSPACE_ZIP}').Length / 1MB\"", returnStdout: true).trim()
                    echo "✅ 打包完成：${ZIP_NAME} (大小: ${archiveSize} MB)"
                }
            }
        }
		
		stage('3. 推送文件到目标服务器') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
					echo "推送ZIP到远程服务器：C:\\PublishBak\\"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: env.ZIP_NAME,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
				}
			}
		}
		
		stage('4. 回滚') {
			when { expression { params.ACTION == 'rollback' } }
			steps {
				script {
					def rollbackBuild = params.ROLLBACK_BUILD.trim()
					echo "回滚到构建号: ${rollbackBuild}"
					
					// 构建回滚ZIP文件名
					def rollbackZipName = "${SITE_NAME}_${rollbackBuild}.7z"
					def rollbackZipPath = "${WORKSPACE}\\${rollbackZipName}"
					
					// 检查回滚文件是否存在
					if (!fileExists(rollbackZipPath)) {
						error("找不到回滚文件: ${rollbackZipPath}")
					}
					echo "✅ 找到回滚文件: ${rollbackZipName}"
					
					sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: rollbackZipName,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
					// 设置部署ZIP名称（使用环境变量）
					env.DEPLOY_ZIP_NAME = rollbackZipName
            
					echo "✅ 回滚文件推送完成"
					echo "部署ZIP名称设置为: ${env.DEPLOY_ZIP_NAME}"
				}
			}
		}
		
		stage('5. 远程部署iis站点') {
            steps {
                script {
					// 获取要部署的ZIP文件名
                    def deployZip = (params.ACTION == 'rollback') ? env.DEPLOY_ZIP_NAME : env.ZIP_NAME
					
					echo "开始远程部署站点"
					echo "操作类型: ${params.ACTION}"
                    echo "部署ZIP文件: ${deployZip}"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        execCommand: "chcp 65001 && powershell -ExecutionPolicy Bypass -File ${IIS_SCRIPT} -projectName ${JOB_NAME} -zipFile ${deployZip} -siteName ${SITE_NAME} -port ${IIS_PORT} -iisDir ${IIS_DIR}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
					
					// 3. 使用curl验证IIS站点
					echo "尝试从Jenkins访问（二次验证）"
					try {
						statusCode = bat(script: "@echo off & curl -s -o nul -w \"%%{http_code}\" ${env.IIS_CHECK_URL}", returnStdout: true).trim().split('\n')[-1].trim()
						echo "Jenkins访问响应码: ${statusCode}"
						if (statusCode == "200") {
							echo "✅ Jenkins可直接访问站点"
						} else {
							echo "⚠️ Jenkins无法直接访问，但远程服务器已验证成功"
						}
					} catch (Exception e) {
						echo "⚠️ Jenkins访问失败: ${e.getMessage()}"
						echo "✅ 部署已成功，远程服务器验证通过"
					}
				}
			}
		}
		
		stage('6. 执行SQL脚本') {
			when { expression { params.RunSQL == 'yes' && params.ACTION == 'deploy' } }
			steps {
				script {
					def sqlNamesParam = params.SQLNames ?: ""
					def sqlFiles = sqlNamesParam.split(',').collect { it.trim() }
					sqlFiles = sqlFiles.findAll { it != "" }
					if (!sqlFiles) return
            
					// 记录失败的文件
					def failed = []
            
					withCredentials([usernamePassword(credentialsId: env.SQL_CRED, usernameVariable: 'SQL_USER', passwordVariable: 'SQL_PASSWORD')]) {
						sqlFiles.eachWithIndex { sqlFile, idx ->
							def name = sqlFile.contains('\\') ? sqlFile.substring(sqlFile.lastIndexOf('\\') + 1) : sqlFile
							def tempDir = "${env.SOURCE_DIR}\\temp_sql_${idx+1}"
							echo "执行 ${idx+1}/${sqlFiles.size()}: $name"
                    
							def result = powershell(
								returnStatus: true,
								script: """
									\$d = '${tempDir}'
									if (Test-Path \$d) { Remove-Item \$d -Recurse -Force }
									New-Item -ItemType Directory -Path \$d -Force | Out-Null
									Copy-Item '${env.SQL_SCRIPT_PATH}\\${sqlFile}' \$d -Force
									& '${env.SQL_SCRIPT}' -sqlDir \$d -dbHost '${env.SQL_SERVER}' -dbName '${env.SQL_DATABASE}' -dbUser '${SQL_USER}' -dbPassword '${SQL_PASSWORD}' 2>&1
								"""
							)
							if (result != 0) {
								echo "❌ 失败: $name"
								failed += name
							} else {
								echo "✅ 成功: $name"
							}
						}
					}
					if (failed) error("❌ SQL执行失败: ${failed.join(', ')}")
					echo "✅ 所有SQL执行成功"
				}
			}
		}
	}
    
    post {
        success { echo "✅ 全流程发布成功" }
        failure { echo "❌ 发布失败，请检查日志" }
    }
}
~~~



## 3. 编译/发布/运行脚本

### a. build_P1_Web.bat

执行已有的编译脚本（整理军哥的编译发布脚本。在其基础上稍作修改）

~~~bash
@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 设置变量
set REPO_DIR=C:\GitAPP\FAP1
set RELEASE_BRANCH=release
set PUBLISH_DIR=C:\Publish\P1\P1_Web_release
set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\18\Professional\MSBuild\Current\Bin\MSBuild.exe"
set PROJECT_FILE=%REPO_DIR%\project\P1.Web\P1.Web.csproj
set SOLUTION_FILE=%REPO_DIR%\project\FAP1.sln
set PACKAGES_DIR=%REPO_DIR%\project\packages

echo [1] 切换到项目目录
if not exist "%REPO_DIR%" (
    echo 错误：仓库目录不存在 %REPO_DIR%
    exit /b 1
)
cd /d "%REPO_DIR%"

:: （新增）放弃所有本地修改动作
git checkout -- .
git clean -fd

echo [2] 拉取最新 release 分支代码
git checkout %RELEASE_BRANCH% 2>nul
if errorlevel 1 (
    echo 错误：无法切换到分支 %RELEASE_BRANCH%
    exit /b 1
)

git pull origin %RELEASE_BRANCH%
if errorlevel 1 (
    echo 错误：拉取分支 %RELEASE_BRANCH% 失败
    exit /b 1
)

:: （新增）依赖项还原
echo 正在还原 NuGet 包...
%MSBUILD_PATH% "%SOLUTION_FILE%" -t:Restore -p:RestorePackagesConfig=true -p:RestoreRepositoryPath="%PACKAGES_DIR%" -p:Configuration=Release -p:Platform="Any CPU"

if errorlevel 1 (
    echo 错误：依赖包还原失败
    exit /b 1
)

echo [3] 清理旧发布目录
if exist "%PUBLISH_DIR%" (
    echo 删除旧目录：%PUBLISH_DIR%
    rmdir /s /q "%PUBLISH_DIR%"
    if errorlevel 1 (
        echo 警告：删除旧目录失败，尝试继续执行
    )
)

mkdir "%PUBLISH_DIR%" 2>nul
if not exist "%PUBLISH_DIR%" (
    echo 错误：创建发布目录失败
    exit /b 1
)

echo [4] 编译项目并发布
if not exist %MSBUILD_PATH% (
    echo 错误：MSBuild 路径不存在 %MSBUILD_PATH%
    exit /b 1
)

%MSBUILD_PATH% "%PROJECT_FILE%" /p:Configuration=Release /p:DeployOnBuild=true /p:PublishProfile=FolderProfile /p:PublishDir="%PUBLISH_DIR%\" /v:m

if errorlevel 1 (
    echo 错误：项目编译发布失败
    exit /b 1
)

echo [5] 发布完成，目录：%PUBLISH_DIR%

:: 显示发布目录内容
echo 发布内容：
dir "%PUBLISH_DIR%" | find "/"

endlocal
~~~



### b. deploy_iis.ps1

接收 Jenkins 传递来的参数以运行脚本内容

> ps：该文件编码字符集格式设置为 ”中文 GB2312“

~~~powershell
param(
    [string]$projectName,
    [string]$zipFile,
    [string]$siteName,
    [string]$port,
    [string]$iisDir
)

# 路径配置
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$physicalPath = $iisDir
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"

Write-Host "=========================================="
Write-Host "部署站点: $siteName (端口: $port)"
Write-Host "=========================================="

# 1. 检查文件
if (-not (Test-Path $sourcePath)) {
    Write-Host "[错误] 找不到文件: $sourcePath"
    exit 1
}
Write-Host "[OK] 源文件大小: $([math]::Round((Get-Item $sourcePath).Length/1MB,2)) MB"

# 2. 加载IIS模块
Import-Module WebAdministration

# 3. 停止站点和应用池
Write-Host "[1/4] 停止站点..."
Stop-Website -Name $siteName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 5
Stop-WebAppPool -Name $siteName -ErrorAction SilentlyContinue
Write-Host "[OK] 服务已停止"
# 等待释放
Start-Sleep -Seconds 10
Write-Host ""

# 4. 确保目录存在
if (-not (Test-Path $physicalPath)) {
    New-Item -ItemType Directory -Path $physicalPath -Force | Out-Null
}

# 5. 解压新文件（覆盖现有文件）
Write-Host "[2/4] 正在解压文件..."
try {
	# 使用 7z 解压
    & $sevenZipPath x $sourcePath -o"$physicalPath" -y
    if ($LASTEXITCODE -ne 0) { throw "7z解压失败" }
}
catch {
    Write-Host "[ERROR] 解压失败: $_"
    exit 1
}
Write-Host "[OK] 解压完成"
Write-Host ""

# 6. 启动站点和应用池
Write-Host "[3/4] 启动应用池..."
Start-WebAppPool -Name $siteName
Start-Sleep -Seconds 5
Restart-WebAppPool -Name $siteName
Start-Sleep -Seconds 5

Write-Host "[4/4] 启动站点..."
Start-Website -Name $siteName
Start-Sleep -Seconds 5

# 7. 验证站点本地访问（自动轮询 3 个地址）
Write-Host ""
Write-Host "[INFO] 开始验证站点访问 (轮询3个地址)..."
$urls = @(
    "http://localhost:$port",
    "http://localhost:$port/swagger/index.html",
    "http://localhost:$port/swagger/ui/index"
)

$maxRetries = 3
$isSuccess = $false

for ($i = 1; $i -le $maxRetries; $i++) {
    Write-Host "`n  尝试 $i/$maxRetries ..."
    
    foreach($url in $urls) {
        try {
            $response = Invoke-WebRequest -Uri $url -UseBasicParsing -ErrorAction Stop
            $statusCode = [int]$response.StatusCode
            
            Write-Host "  测试地址 : $url  -> 响应码: $statusCode"
            
            if ($statusCode -eq 200 -or ($statusCode -ge 300 -and $statusCode -lt 400)) {
                Write-Host "[OK] 验证成功 -> $url"
                $isSuccess = $true
                break
            }
        }
        catch { }
    }

    if ($isSuccess) { break }

    Write-Host "  等待 30 秒后重试..."
    Start-Sleep -Seconds 30
}

if (-not $isSuccess) {
    Write-Host "[错误] 网站无法访问"
    exit 1
}

# 9. 显示结果
Write-Host "=================================================="
Write-Host "部署成功!"
Write-Host "站点地址: http://localhost:$port"
Write-Host "物理路径: $physicalPath"
Write-Host "=================================================="
exit 0
~~~



### c. run_sql.ps1

接收 Jenkins 传递来的参数以运行脚本内容

> 传参格式，例如：abc.sql,efg.sql。还可以传递子目录，例如：2026-01-01 abc/1.sql,2026-01-01 abc/2.sql
>
> ps：该文件编码字符集格式设置为 ”中文 GB2312“

~~~powershell
param(
    [string]$sqlDir,
    [string]$dbHost,
    [string]$dbName,
    [string]$dbUser,
    [string]$dbPassword
)

if (-not (Test-Path $sqlDir)) { 
    Write-Host "[ERROR] SQL目录不存在: $sqlDir"
    exit 1 
}

Set-Location $sqlDir
# 按文件名排序
$sqlFiles = Get-ChildItem -Filter *.sql | Sort-Object Name

if ($sqlFiles.Count -eq 0) { 
    Write-Host "[INFO] 没有找到SQL文件"
    exit 1 
}

Write-Host "找到 $($sqlFiles.Count) 个SQL文件"
$failCount = 0

foreach ($sqlFile in $sqlFiles) {
	Write-Host ""
    Write-Host "执行: $($sqlFile.Name)"
    
	sqlcmd -S $dbHost -d $dbName -U $dbUser -P $dbPassword -I -i "`"$($sqlFile.FullName)`"" -r -C -f 65001
    
    if ($LASTEXITCODE -ne 0) { 
        Write-Host "[ERROR] 执行失败"
        $failCount++
    } else { 
        Write-Host "[OK] 成功"
    }
}

if ($failCount -gt 0) { exit 1 }
exit 0
~~~



# 4、Service 服务自动化部署

以 **P1_QuartzServer** 项目举例：



## 1. 流程

### a. 项目目录

Jenkins 服务器

```bash
C:\
├── GitAPP/						# 存放从gitlab中下拉的项目源码
├── Scripts/					# 项目编译构建脚本
├── Publish/					# 构建后存放发布目录（删configs目录、打压缩包用）
└── ProgramData
    └── Jenkins
    	 └── .jenkins
    		 └── workspace		# Jenkins流水线目录（Jenkins自身存放一份zip压缩包，回滚用）
```



目标服务器

```bash
C:\
├── PublishBak/					# 接收远程zip包目录（回滚用。会根据Jenkins的构建号进行回滚）
├── ServerApps/					# 部署service服务目录
└── deploy_winservice.ps1		# 执行service服务部署脚本（接收Jenkins传递的参数）
```



### b. 流程介绍

<img src="assets\2-6.png">

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 执行==编译脚本==：拉取 release分支、清理旧发布目录、安装依赖包、编译；
   2. 找到编译目录：删除指定目录及文件（`\configs`, `quartz_jobs.xml`）、将该目录文件打包成 **zip包**；
   3. 将打包好的 **zip包** 推送到目标服务器指定目录下（前面 Jenkins 配置全局变量 **publish over ssh**）；
   4. 远程执行 ==service 服务部署脚本==：停止已运行服务、解压缩 **zip包**、重启服务；
3. 如果选择了回滚。Jenkins 只执行上面的第 4 步（先在远程服务器上找到指定构建号 **zip包**，再部署站点）；



## 2. 完整流水线代码

~~~groovy
// P1.QuartzServer
pipeline {
    agent any
    
    parameters {
        choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }
    
    environment {
        // 服务配置
		IIS_SERVER = "192.168.2.247"
		SERVICE_NAME = "P1.QuartzServer"
		SERVICE_SCRIPT = "C:\\deploy_winservice.ps1"
		SERVICE_DIR = "C:\\ServerApps\\P1.QuartzServer"
        
        // 构建与发布配置
		SCRIPT = "C:\\Scripts\\P1\\build_P1_QuartzServer.bat"
        SOURCE_DIR = "C:\\GitAPP\\FAP1\\project\\P1.QuartzServer\\bin\\Release"
		PUBLISH_DIR = "C:\\Publish\\P1\\P1_QuartzServer_release"
        SEVENZIP_PATH = "C:\\Program Files\\7-Zip\\7z.exe"
        ZIP_NAME = "${SERVICE_NAME}_${BUILD_NUMBER}.7z"
        WORKSPACE_ZIP = "${WORKSPACE}\\${ZIP_NAME}"
    }
    
    stages {
        stage('1. 编译并打包Service文件') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "执行编译脚本：${SCRIPT}"
                    def batResult = bat(script: "${SCRIPT}", returnStatus: true)
                    if (batResult != 0) { error("编译失败，状态码：${batResult}") }
                    echo "✅ 编译完成"
                    
                    // 检查目录是否为空、大小是否 >= 1MB
                    def check = powershell(script: """
                        \$dir = '${env.SOURCE_DIR}'
                        
                        # 获取所有文件
                        \$files = Get-ChildItem \$dir -Recurse -File
                        # 无文件 → 失败
                        if (\$files.Count -eq 0) { exit 1 }
    
                        # 大小 <1MB → 失败
                        \$size = (\$files | Measure-Object Length -Sum).Sum
                        if (\$size -lt 1MB) { exit 1 }
                    """, returnStatus: true)
                    if (check != 0) {
                        error("❌ 发布目录无效：目录为空/小于1MB")
                    }
                }
            }
        }
        
        stage('2. 打包成ZIP') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "=========================================="
                    echo "开始打包 Service 文件"
                    echo "=========================================="
                    
                    // 1. 清理并重建发布目录
                    echo "[1/5] 清理发布目录..."
                    bat "if exist \"${PUBLISH_DIR}\" rmdir /s /q \"${PUBLISH_DIR}\""
                    bat "mkdir \"${PUBLISH_DIR}\""
                    
                    // 2. 复制所有文件到发布目录（不再筛选当天文件）
					echo "[2/5] 复制所有文件到发布目录..."
					bat "xcopy /E /I /Y \"${SOURCE_DIR}\" \"${PUBLISH_DIR}\""
					powershell """
						\$src = '${env.SOURCE_DIR}'
						\$dst = '${env.PUBLISH_DIR}'
						\$files = Get-ChildItem \$src -Recurse -File
						Write-Host "已复制文件总数: \$(\$files.Count)"
						Write-Host "✅ 文件复制完成"
					"""
                    
                    // 3. 删除排除的目录
                    echo "[3/5] 删除排除目录..."
                    bat "if exist \"${PUBLISH_DIR}\\Configs\" rd /s /q \"${PUBLISH_DIR}\\Configs\""
                    bat "if exist \"${PUBLISH_DIR}\\app.publish\" rd /s /q \"${PUBLISH_DIR}\\app.publish\""
                    
                    // 4. 删除排除的文件
                    echo "[4/5] 删除排除文件..."
                    bat """
						cd /d \"${env.PUBLISH_DIR}\"
						del /q *.application *.manifest quartz_jobs.xml 2>nul
					"""
                    
                    // 5. 打包成 7z 压缩包
                    echo "[5/5] 打包成压缩文件"
                    bat """
                        \"${env.SEVENZIP_PATH}\" a -t7z \"${env.WORKSPACE_ZIP}\" \"${env.PUBLISH_DIR}\\*\" -mx=5 -mmt
                    """
                    
                    if (!fileExists(WORKSPACE_ZIP)) { error("ZIP打包失败：${WORKSPACE_ZIP}不存在") }
                    
                    // 显示压缩包大小
                    def archiveSize = bat(script: "powershell -Command \"(Get-Item '${env.WORKSPACE_ZIP}').Length / 1MB\"", returnStdout: true).trim()
                    echo "✅ 打包完成：${ZIP_NAME} (大小: ${archiveSize} MB)"
                }
            }
        }
        
        stage('3. 推送文件到目标服务器') {
            when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "推送ZIP到远程服务器：C:\\PublishBak\\"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: env.IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: env.ZIP_NAME,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
                }
            }
        }
        
        stage('4. 回滚') {
            when { expression { params.ACTION == 'rollback' } }
            steps {
                script {
                    def rollbackBuild = params.ROLLBACK_BUILD.trim()
                    echo "回滚到构建号: ${rollbackBuild}"
                    
                    def rollbackZipName = "${SERVICE_NAME}_${rollbackBuild}.7z"
                    def rollbackZipPath = "${WORKSPACE}\\${rollbackZipName}"
                    
                    if (!fileExists(rollbackZipPath)) {
                        error("找不到回滚文件: ${rollbackZipPath}")
                    }
                    echo "✅ 找到回滚文件: ${rollbackZipName}"
                    
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: env.IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: rollbackZipName,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
                    env.DEPLOY_ZIP_NAME = rollbackZipName
                    echo "✅ 回滚文件推送完成"
                    echo "部署ZIP名称设置为: ${env.DEPLOY_ZIP_NAME}"
                }
            }
        }
        
        stage('5. 远程部署Windows Service') {
            steps {
                script {
                    def deployZip = (params.ACTION == 'rollback') ? env.DEPLOY_ZIP_NAME : env.ZIP_NAME
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: env.IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        execCommand: "chcp 65001 && powershell -ExecutionPolicy Bypass -File ${SERVICE_SCRIPT} -projectName ${JOB_NAME} -zipFile ${deployZip} -serviceDir ${SERVICE_DIR} -serviceName ${SERVICE_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
                    echo "✅ Windows Service 部署完成"
                }
            }
        }
    }
    
    post {
        success { echo "✅ 全流程发布成功" }
        failure { echo "❌ 发布失败，请检查日志" }
    }
}
~~~



## 3. 编译/运行脚本

### a. build_P1_QuartzServer.bat

执行已有的编译脚本（整理军哥的编译发布脚本。在其基础上稍作修改）

~~~bash
@echo off
chcp 65001 > nul
setlocal

:: 设置变量
set REPO_DIR=C:\GitAPP\FAP1
set CONFIG=Release
set OUTPUT_DIR=C:\GitAPP\FAP1\project\P1.QuartzServer\bin\Release
set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\18\Professional\MSBuild\Current\Bin\MSBuild.exe"
set PROJECT_FILE=%REPO_DIR%\project\P1.QuartzServer\P1.QuartzServer.csproj
set SOLUTION_FILE=%REPO_DIR%\project\FAP1.sln
set PACKAGES_DIR=%REPO_DIR%\project\packages
set BRANCH=release

echo 开始编译流程...

:: 切换到仓库目录
cd /d "%REPO_DIR%"

:: （新增）放弃所有本地修改动作
git checkout -- .
git clean -fd

:: 拉取最新代码
echo 拉取最新代码 (分支: %BRANCH%)...
git fetch origin
git checkout %BRANCH%
git pull origin %BRANCH%

if errorlevel 1 (
    echo 错误: 代码拉取失败
    exit /b 1
)

:: 清理输出目录
if exist "%OUTPUT_DIR%" rmdir /s /q "%OUTPUT_DIR%"
mkdir "%OUTPUT_DIR%"

:: 还原NuGet包
echo 还原NuGet包...
%MSBUILD_PATH% "%SOLUTION_FILE%" -t:Restore -p:RestorePackagesConfig=true -p:RestoreRepositoryPath="%PACKAGES_DIR%" -p:Configuration=Release -p:Platform="Any CPU"

:: 编译项目 - 修正后的命令
echo 编译项目...
%MSBUILD_PATH% "%PROJECT_FILE%" /t:Rebuild /p:Configuration=%CONFIG% /p:Platform="Any CPU" /p:OutputPath="%OUTPUT_DIR%" /v:minimal

if errorlevel 1 (
    echo 编译失败!
    exit /b 1
) else (
    echo 编译成功! 输出目录: %OUTPUT_DIR%
)

endlocal
~~~



### b. deploy_winservice.ps1

接收 Jenkins 传递来的参数以运行脚本内容

> ps：该文件编码字符集格式设置为 ”中文 GB2312“

~~~powershell
param(
    [string]$projectName,
    [string]$zipFile,
    [string]$serviceDir,
	[string]$serviceName
)

Write-Host "=========================================="
Write-Host "项目: $projectName | ZIP: $zipFile"
Write-Host "=========================================="

# 路径配置
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$servicePath = $serviceDir
$tempPath = "C:\Temp\$projectName"
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"

# 1. 检查文件
if (-not (Test-Path $sourcePath)) {
    Write-Host "[错误] 找不到文件"
    exit 1
}
Write-Host "源文件大小: $([math]::Round((Get-Item $sourcePath).Length/1MB,2)) MB"

# 停止服务
Write-Host "[1/4] 停止服务..."
Stop-Service $serviceName -Force -ErrorAction SilentlyContinue
Start-Sleep -s 5

# 解压文件到临时目录
Write-Host "[2/4] 解压文件..."
if (Test-Path $tempPath) { Remove-Item $tempPath -Recurse -Force }
New-Item -ItemType Directory -Path $tempPath -Force | Out-Null
& $sevenZipPath x "$sourcePath" -o"$tempPath" -y
Start-Sleep -s 3

# 覆盖文件
Write-Host "[3/4] 覆盖文件..."
Copy-Item -Path "$tempPath\*" -Destination $servicePath -Recurse -Force
Remove-Item $tempPath -Recurse -Force
Start-Sleep -s 3

# 启动服务
Write-Host "[4/4] 启动服务..."
Start-Service $serviceName
Start-Sleep -s 5

if ((Get-Service $serviceName).Status -eq 'Running') {
    Write-Host "部署成功！服务运行正常"
    exit 0
} else {
    Write-Host "[错误] 服务启动失败"
    exit 1
}
~~~



## 4. 手动 停止/删除 service服务

补充：手动 停止/删除 service服务 方法

~~~bash
# 获取指定的服务
Get-Service | Where-Object {$_.Name -like "*Quartz*" -or $_.DisplayName -like "*Quartz*"}

# 停止并删除服务
sc.exe stop "P1.QuartzServer"
Start-Sleep -Seconds 2
sc.exe delete "P1.QuartzServer"
~~~



# 5、项目管理自动化部署

前后端分离项目。ProManageWeb项目，由 Nginx 发布；ProManage项目，由 IIS 发布

- 前端源码：http://192.168.2.105:8000/neewer/business/ProManageWeb
- 后端源码：http://192.168.2.105:8000/neewer/business/ProManage



Jenkins 流水线会编译前端项目代码，然后推送到目标服务器去执行 Nginx 服务

Jenkins 流水线会编译后端项目代码，然后推送到目标服务器去执行 IIS 服务

> 后端验证访问：http://localhost:19001/swagger/index.html



## 1. 准备工作

### a. 项目目录

Jenkins 服务器

```bash
C:\
├── GitAPP/						# 存放从gitlab中下拉的项目源码
├── Scripts/					# 项目编译构建脚本
├── Publish/					# 构建后存放发布目录（删configs目录、打压缩包用）
└── ProgramData
    └── Jenkins
    	 └── .jenkins
    		 └── workspace		# Jenkins流水线目录（Jenkins自身存放一份zip压缩包，回滚用）
```



目标服务器

```bash
C:\
├── PublishBak/					# 接收远程zip包目录（回滚用。会根据Jenkins的构建号进行回滚）
├── nginx-1.27.5/				# nginx服务启动、部署、配置文件目录
├── Redis-x64-5.0.14.1/			# redis服务启动目录
├── Websites/						# 部署iis站点目录
├── deploy_nginx.ps1			# 执行nginx服务部署脚本（接收Jenkins传递的参数）
└── deploy_iis.ps1				# 执行iis站点部署脚本（接收Jenkins传递的参数）
```



### b. 安装基础软件

1、Jenkins 服务器提前安装、配置好如下内容：

> 将在 Jenkins 服务器跑编译脚本，然后推送到目标服务器

1. 官网安装 node.js（V22.22.1 LTS版本）https://nodejs.cn/en/download
2. 安装 Git https://git-scm.cn/install/
3. 安装 pnpm

```bash
npm install -g pnpm
pnpm config set registry https://registry.npmmirror.com		# 设置国内淘宝镜像源

node -v
pnpm -v
git -v
```



2、目标服务器提前安装、配置好如下内容：

1. IIS 服务（其应用程序池应为：**无托管代码** 模式）
2. 安装 Nginx（nginx-1.27.5版本）

默认安装在 C:\nginx-1.27.5 即可。config 文件存储在 conf目录中、html文件存储在 html目录中

```bash
C:\nginx-1.27.5
├── conf
│   ├── nginx.conf		# 保留主配置文件
│   └── test.conf		# 可拆分将核心业务逻辑额外存放conf文件（非必须。可都写在nginx.conf下）
├── html
│   └── dist			# 前端项目静态文件
├── logs
└── nginx.exe
```

3. 安装 Redis（Redis-x64-5.0.14.1版本）

默认安装在 C:\Redis-x64-5.0.14.1 即可。提前在 redis.windows.conf 配置 连接方式 + redis 密码

~~~bash
# 修改如下内容

# bind 127.0.0.1 -::1		  # 注释（可外界访问）
requirepass neewer!123		  # 自行修改密码
~~~



### c. 启动 Nginx

使用命令行方式启动。后续会使用脚本 加载 Nginx 配置信息

```bash
C:\Users\Administrator>cd C:\nginx-1.27.5

C:\nginx-1.27.5>start nginx

C:\nginx-1.27.5>tasklist /fi "imagename eq nginx.exe"

映像名称                       PID 会话名              会话#       内存使用
========================= ======== ================ =========== ============
nginx.exe                     9312 RDP-Tcp#10                 2      7,016 K
nginx.exe                     9232 RDP-Tcp#10                 2      7,336 K

C:\nginx-1.27.5>nginx -s stop
```



Nginx 脚本（提前在目标服务器配置好。后续 Jenkins 流水线只会修改 Nginx 目录下的 html，并重启服务

举例参考：nginx.conf + test.conf（可选。或者全部部署在 nginx.conf）

```nginx
# nginx.conf					# 主配置文件
worker_processes  1;			# windows不使用auto参数（默认1或选择cpu核心数）

events {
    worker_connections 2048;  	# 默认是1024，提升并发连接数
}

http {
    include       mime.types;
    default_type  application/octet-stream;

    sendfile        on;
    keepalive_timeout  65;
    client_max_body_size 100m;

    # 代理缓冲优化
    proxy_buffering on;
    proxy_buffers 16 64k;
    proxy_busy_buffers_size 128k;
    proxy_temp_file_write_size 128k;

    # Gzip 压缩，减少传输负载
    gzip on;
    gzip_types text/plain application/xml text/css application/javascript application/x-javascript application/json;
	
	include test.conf;			# 引用 conf 目录下的 test.conf 文件（要确保该文件存在）
}
```

```nginx
# test.conf			# 核心业务逻辑配置文件（只要server块的内容即可）
# ----------------- Server on port 8018 -----------------
server {
    listen       8018;
    server_name  localhost;

    location / {
        alias html/dist/; 
        index  index.html index.htm;
    }

    location /api/ {
        proxy_pass http://192.168.2.247:19001/api/;
		# proxy_pass http://neewersystem.com:19001/api/;		# 生产用
        proxy_http_version 1.1;
        proxy_set_header Connection "";

        proxy_set_header Host $host;
        proxy_set_header Cookie $http_cookie;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_connect_timeout 60s;
        proxy_read_timeout 60s;
        proxy_send_timeout 60s;

        add_header Access-Control-Allow-Origin *;
        add_header Access-Control-Allow-Headers X-Requested-With,Content-Type;
        add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';

        if ($request_method = 'OPTIONS') {
            add_header Access-Control-Allow-Origin *;
            add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
            add_header Access-Control-Allow-Headers 'X-Requested-With, Content-Type';
            add_header Access-Control-Max-Age 1728000;
            return 204;
        }
    }

	location /hub/ {
        proxy_pass http://192.168.2.247:19001/hub/;
		# proxy_pass http://neewersystem.com:19001/hub/;		# 生产用
    	proxy_http_version 1.1;
    	proxy_set_header Upgrade $http_upgrade;
    	proxy_set_header Connection "Upgrade";

   		proxy_set_header Host $host;
   		proxy_set_header X-Real-IP $remote_addr;
    	proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    	proxy_set_header X-Forwarded-Proto $scheme;

   		proxy_connect_timeout 60s;
    	proxy_read_timeout 60s;
    	proxy_send_timeout 60s;

		add_header Access-Control-Allow-Origin *;
		add_header Access-Control-Allow-Headers X-Requested-With,Content-Type;
		add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
		add_header Access-Control-Allow-Credentials true;
	}

	location /mobile/ {
        proxy_pass http://192.168.2.247:8018/api/;
		# proxy_pass http://neewersystem.com:8018/api/;		# 生产用
		proxy_http_version 1.1;
		proxy_set_header Connection "";
		
		proxy_set_header Host $host;
		proxy_set_header Cookie $http_cookie;
		proxy_set_header X-Real-IP $remote_addr;
		proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
		proxy_set_header X-Forwarded-Proto $scheme;
		
		proxy_connect_timeout 5s;
		proxy_read_timeout 30s;
		proxy_send_timeout 10s;
		
		add_header Access-Control-Allow-Origin *;
		add_header Access-Control-Allow-Headers X-Requested-With,Content-Type;
		add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
		
		if ($request_method = 'OPTIONS') {
			add_header Access-Control-Allow-Origin *;
			add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
			add_header Access-Control-Allow-Headers 'X-Requested-With, Content-Type';
			add_header Access-Control-Max-Age 1728000;
			return 204;
		}
	}

    error_page 500 502 503 504 /50x.html;
    location = /50x.html {
        root html;
    }
}

# ----------------- Server on port 8081 -----------------
server {
    listen       8088;
    server_name  localhost;

    location / {
        root   html/;
        index  index.html index.htm;
    }

    location /api/ {
		proxy_pass http://localhost:19001/api/;
        proxy_http_version 1.1;
        proxy_set_header Connection "";

        proxy_set_header Host $host;
        proxy_set_header Cookie $http_cookie;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        proxy_connect_timeout 5s;
        proxy_read_timeout 30s;
        proxy_send_timeout 10s;

        add_header Access-Control-Allow-Origin *;
        add_header Access-Control-Allow-Headers X-Requested-With,Content-Type;
        add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';

        if ($request_method = 'OPTIONS') {
            add_header Access-Control-Allow-Origin *;
            add_header Access-Control-Allow-Methods 'GET, POST, OPTIONS';
            add_header Access-Control-Allow-Headers 'X-Requested-With, Content-Type';
            add_header Access-Control-Max-Age 1728000;
            return 204;
        }
    }

    error_page 500 502 503 504 /50x.html;
    location = /50x.html {
        root html;
    }
}
```



### d. 启动 Redis

~~~bash
# redis配置启动命令
cd C:\Redis-x64-5.0.14.1
redis-server.exe redis.windows.conf
~~~



## 2. 前端

该项目采用 `vue-pure-admin` 开源免费且开箱即用的中后台管理系统模版



**流程：**

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 执行==编译脚本==：拉取 master分支、清理旧发布目录、安装依赖包、编译、发布到指定目录；
   2. 找到发布目录：删除指定文件 miniui.js（生产环境需要删除）、将该目录文件打包成 **zip包**；
   3. 将打包好的 **zip包** 推送到目标服务器指定目录下（前面 Jenkins 配置全局变量 **publish over ssh**）；
   4. 远程执行 ==Nginx 部署脚本==：解压缩 **zip包** 到指定 Nginx 静态文件目录，执行 nginx -s reload 更新配置；
3. 如果选择了回滚。Jenkins 只执行上面的第 4 步（先在远程服务器上找到指定构建号 **zip包**，再部署站点）；



### a. build_ProManageWeb.bat

编译脚本

生产环境用的 API 地址已经在 .env.production 文件写死了，不用修改（生产环境下拉 master 分支）

如果要在测试环境的话，取消如下注释，将 API 地址替换为服务器本机的 ip 地址（如下10、11行）

~~~bash
@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion
title Vue 构建部署

set REPO_DIR=C:\GitAPP\ProManageWeb
set BRANCH=master

:: API 地址配置（测试环境才取消注释。取消注释后会自动修改.env.production的两个变量值为如下）
::set API_BASE_URL=http://192.168.2.247:8018
::set SIGNALR_BASE_URL=http://192.168.2.247:8018/hub/notice

echo.
echo ========= 构建开始 =========
cd /d "%REPO_DIR%"

:: （新增）放弃所有本地修改动作
git checkout -- .
git clean -fd

echo [1] 更新代码
git checkout %BRANCH%
git pull origin %BRANCH%

:: 修改 .env.production 文件（只有传递参数时才执行）
echo [2] 配置前端环境变量

if defined API_BASE_URL if defined SIGNALR_BASE_URL (
    echo 检测到 API 地址配置，正在更新 .env.production...
    
    set "ENV_FILE=%REPO_DIR%\.env.production"
    
    if not exist "!ENV_FILE!" (
        echo 错误：.env.production 文件不存在！路径：!ENV_FILE!
        exit /b 1
    )
    
    :: 替换或添加 VITE_API_BASE_URL
    findstr /c:"VITE_API_BASE_URL=" "!ENV_FILE!" >nul
    if errorlevel 1 (
        echo VITE_API_BASE_URL=%API_BASE_URL%/api >> "!ENV_FILE!"
    ) else (
        powershell -Command "(Get-Content '!ENV_FILE!') -replace 'VITE_API_BASE_URL=.*', 'VITE_API_BASE_URL=%API_BASE_URL%/api' | Set-Content '!ENV_FILE!'"
    )
    
    :: 替换或添加 VITE_SIGNALR_BASE_URL
    findstr /c:"VITE_SIGNALR_BASE_URL=" "!ENV_FILE!" >nul
    if errorlevel 1 (
        echo VITE_SIGNALR_BASE_URL=%SIGNALR_BASE_URL% >> "!ENV_FILE!"
    ) else (
        powershell -Command "(Get-Content '!ENV_FILE!') -replace 'VITE_SIGNALR_BASE_URL=.*', 'VITE_SIGNALR_BASE_URL=%SIGNALR_BASE_URL%' | Set-Content '!ENV_FILE!'"
    )
    
    echo .env.production 配置完成
) else (
    echo 未检测到 API 地址配置，跳过 .env.production 修改
)

echo [3] 安装依赖
call pnpm install

echo [4] 打包项目
call cmd /c pnpm build

echo.
echo 编译完成！
~~~



### b. deploy_nginx.ps1

部署 Nginx 脚本

> ps：该文件编码字符集格式设置为 ”中文 GB2312“

~~~powershell
param(
    [string]$projectName,
    [string]$zipFile
)

Write-Host "正在部署 $projectName - $zipFile"

$nginxHome = "C:\nginx-1.27.5"
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$targetDir = "$nginxHome\html\dist"
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"

# 1. 检查解压工具和源文件
if (-not (Test-Path $sevenZipPath)) { Write-Host "错误：未找到7z.exe"; exit 1 }
if (-not (Test-Path $sourcePath)) { Write-Host "错误：源文件不存在"; exit 1 }
Write-Host "[成功] 源文件大小: $([math]::Round((Get-Item $sourcePath).Length/1MB,2)) MB"

# 2. 确保目标目录存在
if (-not (Test-Path $targetDir)) { New-Item -ItemType Directory -Path $targetDir -Force | Out-Null }

# 3. 直接解压覆盖（重要！这行命令保留了所有压缩包里没有的文件）
Write-Host "正在将更新部署到 $targetDir ..."
& $sevenZipPath x $sourcePath -o"$targetDir" -aoa

if ($LASTEXITCODE -ne 0) { 
    Write-Host "错误：解压部署失败" 
    exit 1 
}

# 4. 重载 Nginx
Set-Location $nginxHome
& .\nginx.exe -t
if ($LASTEXITCODE -ne 0) { Write-Host "错误：Nginx配置测试失败"; exit 1 }

& .\nginx.exe -s reload
Write-Host "部署成功！"
exit 0
~~~



### c. 完整流水线代码

~~~groovy
// ProManage_前端
pipeline {
    agent any
	
	parameters {
		choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }

	environment {
		SITE_NAME = "ProManageWeb"
		SCRIPT = "C:\\Scripts\\build_ProManageWeb.bat"
		SOURCE_DIR = "C:\\GitAPP\\ProManageWeb\\dist"
		SEVENZIP_PATH = "C:\\Program Files\\7-Zip\\7z.exe"
		ZIP_NAME = "${SITE_NAME}_${BUILD_NUMBER}.7z"
		WORKSPACE_ZIP = "${WORKSPACE}\\${ZIP_NAME}"
		
		NGINX_SERVER = "192.168.2.247"
		NGINX_SCRIPT = "C:\\deploy_nginx.ps1"
	}
	
	stages {
		stage('1. 拉取代码并构建') {
			when { expression { params.ACTION == 'deploy' } }
			steps {
				script {
                    echo "执行构建脚本：${SCRIPT}"
                    def batResult = bat(script: "${SCRIPT}", returnStatus: true)
                    if (batResult != 0) { error("构建失败，状态码：${batResult}") }
                    echo "✅ 构建完成"
                }
			}
		}
		
		stage('2. 打包成ZIP') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    // 生产环境才需要删除此指定文件 miniui.js"
					//bat """
					//	cd /d \"${env.SOURCE_DIR}\\ganttScripts\\miniui"
					//	del /q miniui.js 2>nul
					//"""
					echo "打包目录：${SOURCE_DIR} → ${WORKSPACE_ZIP}"
                    bat """
                        \"${env.SEVENZIP_PATH}\" a -t7z \"${env.WORKSPACE_ZIP}\" \"${env.SOURCE_DIR}\\*\" -mx=5 -mmt
                    """
                    if (!fileExists(WORKSPACE_ZIP)) { error("7Z打包失败：${WORKSPACE_ZIP}不存在") }
                    
                    def archiveSize = bat(script: "powershell -Command \"(Get-Item '${env.WORKSPACE_ZIP}').Length / 1MB\"", returnStdout: true).trim()
                    echo "✅ 打包完成：${ZIP_NAME} (大小: ${archiveSize} MB)"
                }
            }
		}
		
		stage('3. 推送文件到目标服务器') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
					echo "推送ZIP到远程服务器：C:\\PublishBak\\"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: NGINX_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: env.ZIP_NAME,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
				}
			}
		}
		
		stage('4. 回滚') {
			when { expression { params.ACTION == 'rollback' } }
			steps {
				script {
					def rollbackBuild = params.ROLLBACK_BUILD.trim()
					echo "回滚到构建号: ${rollbackBuild}"
					
					// 构建回滚ZIP文件名
					def rollbackArchiveName = "${SITE_NAME}_${rollbackBuild}.7z"
					def rollbackZipPath = "${WORKSPACE}\\${rollbackZipName}"
					
					// 检查回滚文件是否存在
					if (!fileExists(rollbackZipPath)) {
						error("找不到回滚文件: ${rollbackZipPath}")
					}
					echo "✅ 找到回滚文件: ${rollbackZipName}"
					
					sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: NGINX_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: rollbackZipName,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
					// 设置部署ZIP名称（使用环境变量）
					env.DEPLOY_ZIP_NAME = rollbackZipName
            
					echo "✅ 回滚文件推送完成"
					echo "部署ZIP名称设置为: ${env.DEPLOY_ZIP_NAME}"
				}
			}
		}
		
		stage('5. 远程传输并部署') {
			steps {
				script {
					// 获取要部署的ZIP文件名
                    def deployZip = (params.ACTION == 'rollback') ? env.DEPLOY_ZIP_NAME : env.ZIP_NAME
					
					echo "开始远程部署Nginx应用"
					echo "操作类型: ${params.ACTION}"
                    echo "部署ZIP文件: ${deployZip}"

					sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: NGINX_SERVER,
                                transfers: [
                                    sshTransfer(
                                        execCommand: "chcp 65001 && powershell -ExecutionPolicy Bypass -File ${NGINX_SCRIPT} -projectName ${JOB_NAME} -zipFile ${deployZip}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
				}
				
			}
		}
	}
	
	post {
        success { echo "全流程发布成功" }
        failure { echo "发布失败，请检查日志" }
    }
}
~~~



## 3. 后端

该项目采用 `.net core` 开发，部署在 IIS 上运行



**流程：**

1. 选择操作类型：**deploy、rollback**（若选回滚，需输入回滚的构建号）；
2. 开始跑流水线代码：
   1. 执行==编译脚本==：拉取 master分支、清理旧发布目录、安装依赖包、编译、发布到指定目录；
   2. 找到发布目录：删除指定文件 appsettings.json（生产环境需要删除）、将该目录文件打包成 **zip包**；
   3. 将打包好的 **zip包** 推送到目标服务器指定目录下（前面 Jenkins 配置全局变量 **publish over ssh**）；
   4. 远程执行 ==iis 站点部署脚本==：停止已有站点&应用池、解压缩 **zip包**、重启站点服务、curl验证站点访问；
   5. ==执行SQL脚本==（若开头的 sql脚本 中选择了 **yes**，并指定具体 **sql脚本名称**。那么会执行 sql 脚本操作）；
3. 如果选择了回滚。Jenkins 只执行上面的第 4 步（先在远程服务器上找到指定构建号 **zip包**，再部署站点）；



### a. build_ProManage.bat

编译脚本

生产环境下拉 master 分支

~~~bash
@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 设置变量
set REPO_DIR=C:\GitAPP\ProManage
set PUBLISH_DIR=C:\Publish\ProManageWebAPI
set RELEASE_BRANCH=master
set PROJECT_FILE=%REPO_DIR%\ProManageWebAPI\src\Yi.Abp.Web\Yi.Abp.Web.csproj

echo [1] 切换到项目目录
if not exist "%REPO_DIR%" (
    echo 错误：仓库目录不存在 %REPO_DIR%
    exit /b 1
)
cd /d "%REPO_DIR%"

:: （新增）放弃所有本地修改动作
git checkout -- .
git clean -fd

echo [2] 拉取最新 release 分支代码
git checkout %RELEASE_BRANCH% 2>nul
if errorlevel 1 (
    echo 错误：无法切换到分支 %RELEASE_BRANCH%
    exit /b 1
)

git pull origin %RELEASE_BRANCH%
if errorlevel 1 (
    echo 错误：拉取分支 %RELEASE_BRANCH% 失败
    exit /b 1
)

echo [3] 清理旧发布目录
if exist "%PUBLISH_DIR%" (
    echo 删除旧目录：%PUBLISH_DIR%
    rmdir /s /q "%PUBLISH_DIR%"
    if errorlevel 1 (
        echo 警告：删除旧目录失败，尝试继续执行
    )
)

mkdir "%PUBLISH_DIR%" 2>nul
if not exist "%PUBLISH_DIR%" (
    echo 错误：创建发布目录失败
    exit /b 1
)

echo [4] 编译项目并发布
dotnet publish "%PROJECT_FILE%" -c Release -o "%PUBLISH_DIR%"

if errorlevel 1 (
    echo 编译失败！
    exit /b 1
)

echo [5] 发布完成，目录：%PUBLISH_DIR%

:: 显示发布目录内容
echo 发布内容：
dir "%PUBLISH_DIR%" | find "/"

endlocal
~~~



### b. deploy_iis.ps1

部署 IIS 脚本

目标服务器需提前在 IIS 站点部署相关应用的应用程序池模式：**无托管模式**

> ps：该文件编码字符集格式设置为 ”中文 GB2312“

~~~bash
param(
    [string]$projectName,
    [string]$zipFile,
    [string]$siteName,
    [string]$port,
    [string]$iisDir
)

# 路径配置
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$physicalPath = $iisDir
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"

Write-Host "=========================================="
Write-Host "部署站点: $siteName (端口: $port)"
Write-Host "=========================================="

# 1. 检查文件
if (-not (Test-Path $sourcePath)) {
    Write-Host "[错误] 找不到文件: $sourcePath"
    exit 1
}
Write-Host "[OK] 源文件大小: $([math]::Round((Get-Item $sourcePath).Length/1MB,2)) MB"

# 2. 加载IIS模块
Import-Module WebAdministration

# 3. 停止站点和应用池
Write-Host "[1/4] 停止站点..."
Stop-Website -Name $siteName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 5
Stop-WebAppPool -Name $siteName -ErrorAction SilentlyContinue
Write-Host "[OK] 服务已停止"
# 等待释放
Start-Sleep -Seconds 10
Write-Host ""

# 4. 确保目录存在
if (-not (Test-Path $physicalPath)) {
    New-Item -ItemType Directory -Path $physicalPath -Force | Out-Null
}

# 5. 解压新文件（覆盖现有文件）
Write-Host "[2/4] 正在解压文件..."
try {
	# 使用 7z 解压
    & $sevenZipPath x $sourcePath -o"$physicalPath" -y
    if ($LASTEXITCODE -ne 0) { throw "7z解压失败" }
}
catch {
    Write-Host "[ERROR] 解压失败: $_"
    exit 1
}
Write-Host "[OK] 解压完成"
Write-Host ""

# 6. 启动站点和应用池
Write-Host "[3/4] 启动应用池..."
Start-WebAppPool -Name $siteName
Start-Sleep -Seconds 5
Restart-WebAppPool -Name $siteName
Start-Sleep -Seconds 5

Write-Host "[4/4] 启动站点..."
Start-Website -Name $siteName
Start-Sleep -Seconds 5

# 7. 验证站点本地访问（自动轮询 3 个地址）
Write-Host ""
Write-Host "[INFO] 开始验证站点访问 (轮询3个地址)..."
$urls = @(
    "http://localhost:$port",
    "http://localhost:$port/swagger/index.html",
    "http://localhost:$port/swagger/ui/index"
)

$maxRetries = 3
$isSuccess = $false

for ($i = 1; $i -le $maxRetries; $i++) {
    Write-Host "`n  尝试 $i/$maxRetries ..."
    
    foreach($url in $urls) {
        try {
            $response = Invoke-WebRequest -Uri $url -UseBasicParsing -ErrorAction Stop
            $statusCode = [int]$response.StatusCode
            
            Write-Host "  测试地址 : $url  -> 响应码: $statusCode"
            
            if ($statusCode -eq 200 -or ($statusCode -ge 300 -and $statusCode -lt 400)) {
                Write-Host "[OK] 验证成功 -> $url"
                $isSuccess = $true
                break
            }
        }
        catch { }
    }

    if ($isSuccess) { break }

    Write-Host "  等待 30 秒后重试..."
    Start-Sleep -Seconds 30
}

if (-not $isSuccess) {
    Write-Host "[错误] 网站无法访问"
    exit 1
}

# 9. 显示结果
Write-Host "=================================================="
Write-Host "部署成功!"
Write-Host "站点地址: http://localhost:$port"
Write-Host "物理路径: $physicalPath"
Write-Host "=================================================="
exit 0
~~~



### c. 完整流水线代码

~~~groovy
// ProManage_后端
pipeline {
    agent any
	
	parameters {
		choice(
            name: 'ACTION',
            choices: ['deploy', 'rollback'],
            description: '操作类型'
        )
        string(
            name: 'ROLLBACK_BUILD',
            defaultValue: '',
            description: '要回滚的构建号（例如：11）'
        )
    }
    
    environment {
		// 站点配置
		SITE_NAME = "ProManage"
		IIS_SERVER = "192.168.2.247"
		IIS_SCRIPT = "C:\\deploy_iis.ps1"
		IIS_DIR = "C:\\Websites\\${SITE_NAME}"
		IIS_PORT = "19001"
		IIS_CHECK_URL = "http://${IIS_SERVER}:${IIS_PORT}"
		
		// 构建与发布配置
		SCRIPT = "C:\\Scripts\\build_ProManage.bat"
        SOURCE_DIR = "C:\\Publish\\ProManageWebAPI"
		SEVENZIP_PATH = "C:\\Program Files\\7-Zip\\7z.exe"
		ZIP_NAME = "${SITE_NAME}_${BUILD_NUMBER}.7z"
        WORKSPACE_ZIP = "${WORKSPACE}\\${ZIP_NAME}"
		
		// SQL配置
		SQL_SCRIPT_PATH = "C:\\GitAPP\\ProManage\\ProManageWebAPI\\docs"
        SQL_SERVER = "192.168.2.244"
        SQL_DATABASE = "ProjectManageNeewer"
        SQL_USER = "sa"
		SQL_CRED = "2.244_db"						// 在Jenkins配置数据库连接密钥
		SQL_SCRIPT = "C:\\run_sql.ps1"
    }
    
    stages {
		stage('1. 拉取代码并构建') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
                    echo "执行构建脚本：${SCRIPT}"
                    def batResult = bat(script: "${SCRIPT}", returnStatus: true)
                    if (batResult != 0) { error("构建失败，状态码：${batResult}") }
                    echo "✅ 构建完成"
					
					// 检查目录是否为空、大小是否 >= 1MB
					def check = powershell(script: """
						\$dir = '${env.SOURCE_DIR}'
						
						# 获取所有文件
						\$files = Get-ChildItem \$dir -Recurse -File
						# 无文件 → 失败
						if (\$files.Count -eq 0) { exit 1 }
    
						# 大小 <1MB → 失败
						\$size = (\$files | Measure-Object Length -Sum).Sum
						if (\$size -lt 1MB) { exit 1 }
					""", returnStatus: true)
					if (check != 0) {
						error("❌ 发布目录无效：目录为空/小于1MB")
					}
				}
			}
        }
        
        stage('2. 打包成ZIP') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
					echo "打包目录：${SOURCE_DIR} → ${WORKSPACE_ZIP}"
					
					// 生产环境才需要删除此指定文件 appsettings.json"
					//bat "if exist \"${SOURCE_DIR}\\appsettings.json\" del /q \"${SOURCE_DIR}\\appsettings.json\""

					// 使用 7z 压缩
                    bat """
                        \"${env.SEVENZIP_PATH}\" a -t7z \"${env.WORKSPACE_ZIP}\" \"${env.SOURCE_DIR}\\*\" -mx=5 -mmt
                    """
                    if (!fileExists(WORKSPACE_ZIP)) { error("7Z打包失败：${WORKSPACE_ZIP}不存在") }
                    
                    def archiveSize = bat(script: "powershell -Command \"(Get-Item '${env.WORKSPACE_ZIP}').Length / 1MB\"", returnStdout: true).trim()
                    echo "✅ 打包完成：${ZIP_NAME} (大小: ${archiveSize} MB)"
                }
            }
        }
		
		stage('3. 推送文件到目标服务器') {
			when { expression { params.ACTION == 'deploy' } }
            steps {
                script {
					echo "推送ZIP到远程服务器：C:\\PublishBak\\"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: env.ZIP_NAME,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
				}
			}
		}
		
		stage('4. 回滚') {
			when { expression { params.ACTION == 'rollback' } }
			steps {
				script {
					def rollbackBuild = params.ROLLBACK_BUILD.trim()
					echo "回滚到构建号: ${rollbackBuild}"
					
					// 构建回滚ZIP文件名
					def rollbackArchiveName = "${SITE_NAME}_${rollbackBuild}.7z"
					def rollbackZipPath = "${WORKSPACE}\\${rollbackZipName}"
					
					// 检查回滚文件是否存在
					if (!fileExists(rollbackZipPath)) {
						error("找不到回滚文件: ${rollbackZipPath}")
					}
					echo "✅ 找到回滚文件: ${rollbackZipName}"
					
					sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        sourceFiles: rollbackZipName,
                                        remoteDirectory: "${JOB_NAME}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
					// 设置部署ZIP名称（使用环境变量）
					env.DEPLOY_ZIP_NAME = rollbackZipName
            
					echo "✅ 回滚文件推送完成"
					echo "部署ZIP名称设置为: ${env.DEPLOY_ZIP_NAME}"
				}
			}
		}
		
		stage('5. 远程部署iis站点') {
            steps {
                script {
					// 获取要部署的ZIP文件名
                    def deployZip = (params.ACTION == 'rollback') ? env.DEPLOY_ZIP_NAME : env.ZIP_NAME
					
					echo "开始远程部署站点"
					echo "操作类型: ${params.ACTION}"
                    echo "部署ZIP文件: ${deployZip}"
                    sshPublisher(
                        publishers: [
                            sshPublisherDesc(
                                verbose: true,
                                configName: IIS_SERVER,
                                transfers: [
                                    sshTransfer(
                                        execCommand: "chcp 65001 && powershell -ExecutionPolicy Bypass -File ${IIS_SCRIPT} -projectName ${JOB_NAME} -zipFile ${deployZip} -siteName ${SITE_NAME} -port ${IIS_PORT} -iisDir ${IIS_DIR}",
                                        execTimeout: 300000
                                    )
                                ]
                            )
                        ]
                    )
					
					// 3. 使用curl验证IIS站点
					echo "尝试从Jenkins访问（二次验证）"
					try {
						statusCode = bat(script: "@echo off & curl -s -o nul -w \"%%{http_code}\" ${env.IIS_CHECK_URL}", returnStdout: true).trim().split('\n')[-1].trim()
						echo "Jenkins访问响应码: ${statusCode}"
						if (statusCode == "200") {
							echo "✅ Jenkins可直接访问站点"
						} else {
							echo "⚠️ Jenkins无法直接访问，但远程服务器已验证成功"
						}
					} catch (Exception e) {
						echo "⚠️ Jenkins访问失败: ${e.getMessage()}"
						echo "✅ 部署已成功，远程服务器验证通过"
					}
				}
			}
		}
	}
    
    post {
        success { echo "✅ 全流程发布成功" }
        failure { echo "❌ 发布失败，请检查日志" }
    }
}
~~~



# 6、Jenkins 定时任务

## 1. 方法一：Jenkins自带

**直接在任务中配置定时**

这是 Jenkins 内置的最简单、最直接的方法，无需任何外部脚本，配置一次后任务就会自动定时执行



**操作步骤如下（举例）：**

1. 在 Jenkins 主页面找到 `test_P1.Web` 任务，点击进入；

2. 点击左侧菜单的 **配置**；

3. 在页面中找到 **触发器** (riggers) ；

4. 勾选 **定时构建** (Build periodically) 选项；

5. 在出现的文本框中，按照Cron表达式的格式输入定时时间；

   Cron表达式由5个字段组成，分别对应 `分时日月周`。**示例**：要在每天晚上22:00执行，只需填入 `H 22 * * *` 

6. 点击页面底部的 **保存** (Save)；

配置好后，这个任务就会在每晚十点自动触发了

> ps：H参数就是为了不让多个任务在同一时间一并执行，它会自动错开时间发布



## 2. 方法二：Python API调用

如果出于某种原因不想直接在任务里配置，或者想从外部系统触发，可用 Python脚本 调用 Jenkins 的API



**准备工作：**

首先，需要获取一个用于身份验证的 **API Token**

1. 在 Jenkins 页面右上角点击你的用户名，选择 **Security配置项**
2. 找到 **API Token** 部分，点击 **Add new Token**，输入一个名称后点击生成，并 **记下生成的Token值**



下面是一个可以直接使用的 Python 脚本示例：

~~~python
import requests
from requests.auth import HTTPBasicAuth

# --- Jenkins配置信息 (请修改为实际值) ---
jenkins_url = 'http://你的JenkinsIP:端口'  		# 例如 http://192.168.1.100:8080
job_name = 'pro_ERPQ7.Web'					  # 流水线名称 
username = '你的用户名'           			   # 通常是 admin
api_token = '上面生成的API Token' 			   # 替换为你的API Token

# --- 触发构建 ---
# 构建触发API的URL
build_url = f'{jenkins_url}/job/{job_name}/build'

# 准备基础认证信息
auth = HTTPBasicAuth(username, api_token)

# 发起POST请求，触发构建
try:
    response = requests.post(build_url, auth=auth, timeout=30)

    if response.status_code == 201:
        print(f"✅ 任务 '{job_name}' 已成功触发构建！")
    else:
        print(f"❌ 触发构建失败。状态码: {response.status_code}")
        print(f"响应内容: {response.text}")

except requests.exceptions.RequestException as e:
    print(f"❌ 网络请求出错: {e}")
~~~



**脚本使用（以 windows 服务器为例）**

1. 提前安装好 python 环境；
2. 创建一个 `trigger_job.bat` 文件，内容为：`python C:\path\to\your\trigger_jenkins_job.py`
3. 以管理员身份打开命令提示符，运行命令：

~~~bash
schtasks /create /tn "TriggerJenkinsJob" /tr "C:\path\to\your\trigger_job.bat" /sc daily /st 22:00
~~~

> 以上方法二由 ai 给出的方案，还未实测，仅作参考