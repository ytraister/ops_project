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