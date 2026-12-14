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