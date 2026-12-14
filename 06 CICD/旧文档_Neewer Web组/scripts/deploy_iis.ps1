param(
    [string]$projectName,
    [string]$zipFile,
    [string]$siteName,
    [string]$port
)

# 路径配置
$sourcePath = "C:\PublishBak\$projectName\$zipFile"
$physicalPath = "C:\Websites\$siteName"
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