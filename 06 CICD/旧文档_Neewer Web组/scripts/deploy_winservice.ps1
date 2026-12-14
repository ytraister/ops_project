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