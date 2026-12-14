param(
    [string]$projectName,
    [string]$zipFile,
    [string]$siteName,
    [string]$port,
    [switch]$isCore  		# 如果是 .NET Core 项目需在自动化中添加此参数
)

# 路径配置
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$publishDir = "C:\Websites"
$physicalPath = "$publishDir\$siteName"
$sevenZipPath = "C:\Program Files\7-Zip\7z.exe"

Write-Host "=================================================="
Write-Host "开始部署: $siteName (Port: $port)"
Write-Host "模式: $(if($isCore){".NET Core (No Managed Code)"}else{".NET Framework (v4.0)"})"
Write-Host "=================================================="

# 1. 环境预检
if (-not (Test-Path $sourcePath)) {
    Write-Host "[ERROR] 源文件不存在: $sourcePath"
    exit 1
}
Write-Host "[OK] 源文件大小: $([math]::Round((Get-Item $sourcePath).Length/1MB,2)) MB"

# 加载IIS模块
Import-Module WebAdministration

# 2. 先停止服务（释放端口和文件占用）
Write-Host "[INFO] 正在停止服务以释放端口和文件句柄..."
if (Get-Website -Name $siteName -ErrorAction SilentlyContinue) {
    Stop-Website -Name $siteName -ErrorAction SilentlyContinue
    Stop-WebAppPool -Name $siteName -ErrorAction SilentlyContinue
    Write-Host "[OK] 服务已停止"
    
    # 等待释放
    Start-Sleep -Seconds 10
    Write-Host ""
}

# 3. 服务停止，检查端口
$portInUse = Get-NetTCPConnection -LocalPort $port -ErrorAction SilentlyContinue
if ($portInUse) {
    Write-Host "[ERROR] 端口 $port 已被其他程序占用，请更换端口！"
    exit 1
}
Write-Host "[OK] 端口 $port 可用"

# 4. 准备目录
if (-not (Test-Path $publishDir)) { 
    New-Item -ItemType Directory -Path $publishDir -Force | Out-Null 
}
if (-not (Test-Path $physicalPath)) { 
    New-Item -ItemType Directory -Path $physicalPath -Force | Out-Null 
}
Write-Host "[OK] 目录: $physicalPath"
Write-Host ""

# 5. 解压文件
Write-Host "[INFO] 正在解压..."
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

# 6. 配置 IIS
Write-Host "[INFO] 配置 IIS 应用程序池与站点..."

# 6.1 应用程序池配置
if (-not (Test-Path "IIS:\AppPools\$siteName")) {
	Write-Host "[INFO] 创建应用程序池: $siteName"
    New-Item -Path "IIS:\AppPools\$siteName" -Force | Out-Null
}

# 设置运行时版本
$runtimeVer = if ($isCore) { "" } else { "v4.0" }
Set-ItemProperty "IIS:\AppPools\$siteName" -Name managedRuntimeVersion -Value $runtimeVer
Set-ItemProperty "IIS:\AppPools\$siteName" -Name managedPipelineMode -Value "Integrated"

# 设置空闲超时（0 = 永不超时）
try {
    Set-ItemProperty "IIS:\AppPools\$siteName" -Name processModel.idleTimeout -Value "00:00:00" -ErrorAction SilentlyContinue
} catch {
    Write-Host "[WARN] 无法设置空闲超时，使用默认值"
}

if($runtimeVer){
    Write-Host "[OK] 应用池配置完成 ($runtimeVer)"
} else {
    Write-Host "[OK] 应用池配置完成 (无托管代码)"
}

# 6.2 站点配置
if (Get-Website -Name $siteName -ErrorAction SilentlyContinue) {
    Remove-Website -Name $siteName -ErrorAction SilentlyContinue
}
New-Website -Name $siteName -PhysicalPath $physicalPath -ApplicationPool $siteName -Port $port -Force
Write-Host "[OK] IIS 站点配置完成"

# 7. 启动服务
Write-Host "[INFO] 启动服务..."
Start-WebAppPool -Name $siteName
Start-Sleep -Seconds 3
Restart-WebAppPool -Name $siteName
Start-Sleep -Seconds 3
Start-Website -Name $siteName
Start-Sleep -Seconds 3

# 8. 验证站点本地访问（自动轮询 3 个地址，不判断站点名）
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
    Write-Host "[ERROR] 站点验证失败，所有地址均无法访问"
    exit 1
}

# 9. 显示结果
Write-Host "=================================================="
Write-Host "部署成功!"
Write-Host "站点地址: http://localhost:$port"
Write-Host "物理路径: $physicalPath"
Write-Host "=================================================="
exit 0