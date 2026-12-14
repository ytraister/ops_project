@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion
title Vue 构建部署

set REPO_DIR=C:\GitAPP\ProManageWeb
set BRANCH=master

:: API 地址配置（测试环境才取消注释）
::set API_BASE_URL=http://192.168.2.106:8018
::set SIGNALR_BASE_URL=http://192.168.2.106:8018/hub/notice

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
echo ✅ 编译完成！