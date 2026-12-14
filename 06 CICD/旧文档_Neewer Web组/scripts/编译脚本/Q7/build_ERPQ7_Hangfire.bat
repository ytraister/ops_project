@echo off
chcp 65001 > nul
setlocal enabledelayedexpansion

:: 设置变量
set REPO_DIR=C:\GitAPP\ERPQ7_New
set RELEASE_BRANCH=release
set PUBLISH_DIR=C:\Publish\Q7\ERPQ7_Hangfire_release
::set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\2022\Community\MSBuild\Current\Bin\MSBuild.exe"
set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\18\Professional\MSBuild\Current\Bin\MSBuild.exe"
set PROJECT_FILE=%REPO_DIR%\project\ERPQ7.Hangfire.HttpJob\ERPQ7.Hangfire.HttpJob.csproj
set SOLUTION_FILE=%REPO_DIR%\project\ERPQ7.sln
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
::rd /s /q %userprofile%\.nuget\packages\neewer.observabilitycenter.monitorclient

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

::%MSBUILD_PATH% "%PROJECT_FILE%" /p:Configuration=Release /p:DeployOnBuild=true /p:WebPublishMethod=FileSystem /p:DeleteExistingFiles=true /p:PublishUrl="%PUBLISH_DIR%\" /v:m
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