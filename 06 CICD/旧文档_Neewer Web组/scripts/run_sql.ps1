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
    exit 0 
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