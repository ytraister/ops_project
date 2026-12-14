# CICD 环境部署

本文旨在 WindowsServer 部署 .NET 项目，采用 Jenkins 部署 CICD 自动化



# 1、基础环境部署安装

环境准备

| 系统           | ip            | 应用场景           |
| -------------- | ------------- | ------------------ |
| GitLab         | 192.168.2.105 | 代码仓库           |
| Jenkins        | 192.168.2.106 | CICD 自动化构建    |
| Windows Server | 192.168.2.9   | 目标服务器（发布） |



## 1. GitLab 服务器

准备好 GitLab，以及要部署的项目（略）



## 2. Jenkins 服务器

使用 Windows Server 作为 Jenkins 服务器 部署 .NET 项目。需要安装如下相关应用工具



### a. 安装 Git

1. 下载 Git for Windows 安装包    https://git-scm.com/download/win

2. 安装时保持默认选项，确保 `Git from the command line and also from 3rd-party software` 被选中 

3. 安装完成后，打开 PowerShell 验证：

   ```
   git --version
   ```



### b. 安装 .NET SDK

1. 下载 .NET SDK 8.0、6.0、5.0、10.0 最新版安装包    https://dotnet.microsoft.com/download/dotnet

2. 双击安装，一路下一步

3. 安装完成后，验证：

   ```
   dotnet --info
   ```



### c. 安装 Visual Studio

1. 下载 **VS 2026**  https://visualstudio.microsoft.com/zh-hans/downloads/
2. 运行安装程序，在 **Workloads** 标签页勾选：
   - **.NET desktop build tools**（包含 MSBuild 和 .NET Framework 目标包）
   - **Web development build tools**（如果需要 [ASP.NET](https://asp.net/) 支持）
3. 在 **Individual components** 标签页，确保选中你的项目需要的 .NET Framework 目标包（4.6.1/4.8 等）
4. 点击安装（约需 5-10 分钟）
5. 安装完成后，找到 MSBuild 路径（通常是 `C:\Program Files\Microsoft Visual Studio\18\Professional\MSBuild\Current\Bin\MSBuild.exe`），记下来后面要用



### d. 安装 Jenkins

需要先安装 jdk，可参考：https://developer.aliyun.com/article/1541066

安装 Jenkins 参考：https://www.jenkins.io/doc/book/installing/windows/



## 3. Windows Server 服务器

使用 Windows Server 作为 目标服务器 运行 IIS 服务



### a. 安装 IIS服务

1、安装对应的 Web服务器 IIS 服务 即可（操作略）



2、**.NET Core 项目** 环境必装内容：

- 打开 **IIS管理器**，选择 **应用程序池**，添加 **无托管代码版本**；
- **IIS管理器** 必装模块：AspNetCoreModuleV2；
  - 访问：https://dotnet.microsoft.com/download/dotnet  下载对应版本的 **ASP.NET Core Module v2**



### b. 安装 SSH Server

使用 powershell 管理员默认输入以下脚本内容：



1、安装服务

```bash
# 1. 安装 OpenSSH 服务端
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0

# 2. 启动 SSHD 服务
Start-Service sshd

# 3. 设置为开机自启
Set-Service -Name sshd -StartupType 'Automatic'

# 4. 确认服务正在运行 (Status 应为 Running)
Get-Service sshd
```



2、修改默认端口（建议）

```bash
# 1. 定义新端口
$newPort = "22033"

# 2. 修改配置文件路径 (Windows OpenSSH 默认路径)
$configPath = "$env:ProgramData\ssh\sshd_config"

# 3. 读取内容并替换端口行 (去掉 # 注释并更改数字)
(Get-Content $configPath) -replace '^#?Port 22', "Port $newPort" | Set-Content $configPath

# 4. 添加防火墙规则允许新端口
New-NetFirewallRule -Name "OpenSSH-Server-In-TCP-$newPort" `
    -DisplayName "OpenSSH Server Port $newPort" `
    -Enabled True `
    -Direction Inbound `
    -Protocol TCP `
    -Action Allow `
    -LocalPort $newPort
    
# 5. 重启服务
Restart-Service sshd

# 6. 检查服务状态
Get-Service sshd

# 7. 验证端口是否已在监听
netstat -an | findstr :$newPort
```



3、测试

```bash
# 在其他服务器上对它进行ssh连接
ssh 用户名@服务器IP -p 22033
```



# 2、分析 .NET项目用什么打包工具

通过查看 .csproj 项目文件 进行判断



## 1. .NET Core / .NET 5+ 项目

```xml
<Project Sdk="Microsoft.NET.Sdk">
  <PropertyGroup>
    <TargetFramework>net8.0</TargetFramework>  <!--或 net6.0、net7.0、netcoreapp3.1-->
  </PropertyGroup>
</Project>
```

特点：

- 使用 `Sdk="Microsoft.NET.Sdk"`；
- `TargetFramework` 是 `netX.X` 格式（net8.0、net6.0、netcoreapp3.1）；
- 文件内容简洁，通常只有几行；



## 2. .NET Framework 项目

```xml
<Project ToolsVersion="15.0" DefaultTargets="Build" xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <Import Project="$(MSBuildExtensionsPath)\$(MSBuildToolsVersion)\Microsoft.Common.props" Condition="Exists('$(MSBuildExtensionsPath)\$(MSBuildToolsVersion)\Microsoft.Common.props')" />
  <PropertyGroup>
    <TargetFrameworkVersion>v4.8</TargetFrameworkVersion>  <!-- 或 v4.7.2、v4.6.1 -->
  </PropertyGroup>
  <ItemGroup>
    <Reference Include="System" />
    <Reference Include="System.Core" />
    <Reference Include="System.Web" />
  </ItemGroup>
</Project>
```

特点：

- 没有 `Sdk` 属性；
- `TargetFrameworkVersion` 是 `v4.X` 格式；
- 包含大量的 `Reference` 引用；
- 文件内容复杂，通常几百行；



# 3、手动部署

1、提前下拉项目代码。运行 VS2026 的 .sln 解决方案策略，去重新生成，发布到指定位置；

2、运行部署脚本（军哥的部署脚本）；

3、运行 IIS 服务，指定目录为发布目录，并配置相关端口号信息；

> 在 **IIS管理器** 运行 **.NET Core 项目** 时，需要选择 **无托管代码版本** 进行配置站点



# 4、Jenkins 自动化部署

## 1. Jenkins 配置



### a. 安装插件

到 Jenkins 主页，找到 **Manage Jenkins**，往下拉，找到 **Plugins**，在 **Available plugins** 中搜索必装的插件（Git Parameter、Publish Over SSH）

然后浏览器输出（/restart），举例：http://192.168.2.106:8000/restart 进行重启



### b. 配置 GitLab

由于 Jenkins 以 `SYSTEM` 账户运行，需要在该账户的上下文环境中生成密钥



1、从微软官网下载 [PsExec](https://docs.microsoft.com/en-us/sysinternals/downloads/psexec) 工具，将其解压到一个易于访问的目录，例如 `C:\PSTools\`

~~~bash
# 以 SYSTEM 用户身份打开命令行
C:\PSTools\PsExec.exe -i -s cmd.exe

cd C:\Windows\System32\config\systemprofile\.ssh

# 生成 ED25519 类型的密钥（推荐，更安全高效）
ssh-keygen -t ed25519 -f id_gitlab_target -C "jenkins@gitlab"
~~~



2、将公钥添加到 GitLab

~~~bash
C:\Windows\System32\config\systemprofile\.ssh>type id_gitlab_target.pub
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5...5r40E8wVM30MlQIUoM/Za3 jenkins@system
~~~

访问GitLab网址（以root用户登录），点击管理员头像，找到Edit profile，选择 SSH Keys，粘贴上面的公钥



3、在 Jenkins 界面配置 SSH 私钥

到 Jenkins 主页，找到 **Manage Jenkins**，往下拉，找到 **Credentials**，选择 **全局** ，选择 **Add Credentials**

选择类型：**SSH Username with private key**

- **ID**：gitlab_sshkey
- **Username**：git
- **Private Key**：输入如下密钥的内容

~~~bash
C:\Windows\System32\config\systemprofile\.ssh>type id_gitlab_target
-----BEGIN OPENSSH PRIVATE KEY-----
b3BlbnNzaC1rZXktdjEAAAAABG5vbmUAAAAEbm9uZQAAAAAAAAABAAAAMwAAAAtzc2gtZW
...
40E8wVM30MlQIUoM/Za3AAAADmplbmtpbnNAc3lzdGVtAQIDBAUGBw==
-----END OPENSSH PRIVATE KEY-----
~~~



4、配置 known_hosts

继续在 **SYSTEM 用户的命令行窗口** 中执行以下命令：

~~~bash
# 使用 ssh-keyscan 获取 GitLab 服务器的所有公钥，并追加到 SYSTEM 用户的 known_hosts 文件中
ssh-keyscan -t rsa,ecdsa,ed25519 -p 22033 192.168.2.105 >> C:\Windows\System32\config\systemprofile\.ssh\known_hosts
# 192.168.2.105:22033 SSH-2.0-OpenSSH_7.4
# 192.168.2.105:22033 SSH-2.0-OpenSSH_7.4
# 192.168.2.105:22033 SSH-2.0-OpenSSH_7.4
~~~



### c. 配置 目标服务器

最简单的，可以直接以用户名密码方式进行连接



若需要密钥方式连接，参考如下：

1、在 Jenkins 服务器，生成新的密钥对

~~~bash
# 1. 以 SYSTEM 用户身份打开命令行
C:\PSTools\PsExec.exe -i -s cmd.exe

# 2. 进入 .ssh 目录
cd C:\Windows\System32\config\systemprofile\.ssh

# 3. 生成新的密钥对，指定不同文件名
ssh-keygen -t ed25519 -f id_ed25519_target -C "jenkins@target-server"

# 4. 查看生成的文件
dir

# 5. 查看公钥内容（用于添加到目标服务器）
type id_ed25519_target.pub
~~~



2、将上面复制的公钥添加到目标服务器

~~~bash
# 1. 在目标服务器上以管理员身份运行
mkdir C:\Users\Administrator\.ssh -Force
$pubKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5... jenkins@target-server"
Add-Content -Path "C:\Users\Administrator\.ssh\authorized_keys" -Value $pubKey

# 2. 设置权限
icacls "C:\Users\Administrator\.ssh\authorized_keys" /inheritance:r /grant "Administrator:F"

# 3. 启动 OpenSSH 服务
Restart-Service sshd
~~~

~~~bash
# 修改 Windows OpenSSH 的默认配置文件
# 1. 备份配置文件
Copy-Item "C:\ProgramData\ssh\sshd_config" "C:\ProgramData\ssh\sshd_config.bak"

# 2. 读取配置文件，取消注释，开启密钥认证
$config = Get-Content "C:\ProgramData\ssh\sshd_config"
$config = $config -replace "^#PubkeyAuthentication yes", "PubkeyAuthentication yes"

# 3. 注释掉最后两行 Match Group administrators
$config = $config -replace '^Match Group administrators', '#Match Group administrators'
$config = $config -replace '^\s+AuthorizedKeysFile __PROGRAMDATA__/ssh/administrators_authorized_keys', '#AuthorizedKeysFile __PROGRAMDATA__/ssh/administrators_authorized_keys'

# 4. 保存修改
$config | Set-Content "C:\ProgramData\ssh\sshd_config" -Encoding ASCII

# 5. 验证修改结果
Select-String -Path "C:\ProgramData\ssh\sshd_config" -Pattern "PubkeyAuthentication"

# 6. 重启服务
Restart-Service sshd
~~~



3、在 Jenkins 服务器，配置 known_hosts

~~~bash
# 继续在 SYSTEM 命令行中
ssh-keyscan -t rsa,ecdsa,ed25519 -p 22033 192.168.2.120 >> C:\Windows\System32\config\systemprofile\.ssh\known_hosts
~~~



4、在 Jenkins 中配置 Publish Over SSH

回到 Jenkins Web 界面：

1. **Manage Jenkins** → **System** → **Publish over SSH**
2. 新建 **SSH Server**
3. **Hostname** 填 目标服务器ip地址
4. **Username** 填 `Administrator`
5. **Remote Directory** 留空不填
6. **Port** 填 `22033`
7. 在 **Key** 部分，确保粘贴的是 **私钥** 内容（`id_ed25519_target` 的全部内容）
8. 点击 **Test Configuration**

> ps：**Remote Directory** 留空，Publish Over SSH 默认会传输文件到目标服务器的 C:\Users\Administrator\ 目录下



### d. 配置 数据库

由于需要在 Jenkins 服务器额外执行 sql 脚本。所以配置如下：



在 Jenkins 界面配置 数据库密码

到 Jenkins 主页，找到 **Manage Jenkins**，往下拉，找到 **Credentials**，选择 **全局** ，选择 **Add Credentials**

选择类型：**Username with password**

- **ID**：2.244_db
- **用户名**：<数据库登录用户名>
- **密码**：<数据库登录密码>



## 2. Jenkins 流水线部署

详细部署流程，参考 CICD 操作流程



# 5、补充



## 1. Win2012 R2 SSH安装

~~~bash
cd 'C:\Program Files\OpenSSH-Win64'
powershell.exe -ExecutionPolicy Bypass -File install-sshd.ps1

# 启动服务
net start sshd

# 验证规则是否添加成功
netsh advfirewall firewall show rule name="OpenSSH Server (sshd)"


# 编辑 C:\ProgramData\ssh\sshd_config
# 修改：Port 22033

# 删除旧规则（忽略错误）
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
~~~

