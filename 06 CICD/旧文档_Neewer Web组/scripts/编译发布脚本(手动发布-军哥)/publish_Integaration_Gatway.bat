@echo off
setlocal enabledelayedexpansion

:: 设置变量
set REPO_DIR=F:\GitAPP\Neewer.IntegrationPlatform
set RELEASE_BRANCH=release
set PUBLISH_DIR=F:\Publish\Integaration_Gatway_release
set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\2022\Professional\MSBuild\Current\Bin\MSBuild.exe"
set PROJECT_FILE=%REPO_DIR%\Integration.Gateway\Integration.Gateway.csproj

echo [1] 切换到项目目录
if not exist "%REPO_DIR%" (
    echo 错误：仓库目录不存在 %REPO_DIR%
    pause
    exit /b 1
)
cd /d "%REPO_DIR%"

echo [2] 拉取最新 release 分支代码
git checkout %RELEASE_BRANCH% 2>nul
if errorlevel 1 (
    echo 错误：无法切换到分支 %RELEASE_BRANCH%
    pause
    exit /b 1
)

git pull origin %RELEASE_BRANCH%
if errorlevel 1 (
    echo 错误：拉取分支 %RELEASE_BRANCH% 失败
    pause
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
    pause
    exit /b 1
)

echo [4] 编译项目并发布
if not exist %MSBUILD_PATH% (
    echo 错误：MSBuild 路径不存在 %MSBUILD_PATH%
    pause
    exit /b 1
)

%MSBUILD_PATH% "%PROJECT_FILE%" /p:Configuration=Release /p:DeployOnBuild=true /p:PublishProfile=FolderProfile /p:PublishDir="%PUBLISH_DIR%\" /v:m
if errorlevel 1 (
    echo 错误：项目编译发布失败
    pause
    exit /b 1
)

echo [5] 发布完成，目录：%PUBLISH_DIR%

:: 显示发布目录内容
echo 发布内容：
dir "%PUBLISH_DIR%" | find "/"

endlocal
pause