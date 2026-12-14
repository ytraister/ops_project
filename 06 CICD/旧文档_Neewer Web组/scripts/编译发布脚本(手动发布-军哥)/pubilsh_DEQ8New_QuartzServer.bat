@echo off
setlocal

:: 设置变量
set REPO_DIR=F:\GitAPP\DEQ8_New
set PROJECT_FILE=%REPO_DIR%\project\DEQ8_New.QuartzServer\DEQ8_New.QuartzServer.csproj
set OUTPUT_DIR=F:\Publish\DEQ8New_QuartzServer_release
set MSBUILD_PATH="C:\Program Files\Microsoft Visual Studio\2022\Professional\MSBuild\Current\Bin\MSBuild.exe"
set CONFIG=Release
set PLATFORM=AnyCPU
set BRANCH=release

echo 开始编译流程...

:: 切换到仓库目录
cd /d "%REPO_DIR%"

:: 拉取最新代码
echo 拉取最新代码 (分支: %BRANCH%)...
git fetch origin
git checkout %BRANCH%
git pull origin %BRANCH%

if errorlevel 1 (
    echo 错误: 代码拉取失败
    pause
    exit /b 1
)

:: 清理输出目录
if exist "%OUTPUT_DIR%" rmdir /s /q "%OUTPUT_DIR%"
mkdir "%OUTPUT_DIR%"

:: 还原NuGet包
echo 还原NuGet包...
%MSBUILD_PATH% "%PROJECT_FILE%" /t:Restore /p:Configuration=%CONFIG% /p:Platform=%PLATFORM% /v:quiet

:: 编译项目 - 修正后的命令
echo 编译项目...
%MSBUILD_PATH% "%PROJECT_FILE%" /t:Publish /p:Configuration=%CONFIG% /p:Platform=%PLATFORM% /p:PublishDir="%OUTPUT_DIR%" /v:minimal

if errorlevel 1 (
    echo 编译失败!
    pause
    exit /b 1
) else (
    echo 编译成功! 输出目录: %OUTPUT_DIR%
)

endlocal
pause