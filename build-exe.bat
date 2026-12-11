@echo off
chcp 65001 >nul
setlocal
title MuTools 一键打包 exe
cd /d "%~dp0"

echo ==================================================
echo   MuTools 1.1.0  一键打包 exe
echo ==================================================
echo.

where node >nul 2>nul
if errorlevel 1 (
  echo [X] 没找到 Node.js。装 LTS 版后再运行本脚本：https://nodejs.org/
  pause & exit /b 1
)
where cargo >nul 2>nul
if errorlevel 1 (
  echo [X] 没找到 Rust。装好 rustup 并确认是 MSVC 工具链后再运行：
  echo     https://rustup.rs/
  pause & exit /b 1
)

for /f "delims=" %%v in ('node -v') do echo [OK] Node    %%v
for /f "delims=" %%v in ('cargo -V') do echo [OK] %%v

cd /d "%~dp0MuToolsCode"

if exist "src-tauri\target" (
  echo [..] 清理上次的 Rust 产物，避免锁文件报错
  rmdir /s /q "src-tauri\target" 2>nul
)

if not exist node_modules (
  echo [..] 安装前端依赖
  call npm ci --no-audit --no-fund
  if errorlevel 1 (
    echo [X] npm ci 失败。换源试试：npm config set registry https://registry.npmmirror.com
    pause & exit /b 1
  )
)

echo.
echo [..] 编译便携版 exe（单个 exe，双击即用）
call npm run tauri build -- --no-bundle
if errorlevel 1 (
  echo.
  echo [X] 编译失败。把上面这段红字发我，我按报错改。
  pause & exit /b 1
)

echo.
echo [..] 生成安装包（NSIS，带卸载）
call npm run tauri build -- --bundles nsis
if errorlevel 1 echo [!] 安装包没生成，但便携版 exe 已经能用了

set "OUT=%~dp0输出"
if not exist "%OUT%" mkdir "%OUT%"
copy /y "src-tauri\target\release\mutools.exe" "%OUT%\MuTools-1.1.0-便携版.exe" >nul
if exist "src-tauri\target\release\bundle\nsis" (
  for /r "src-tauri\target\release\bundle\nsis" %%f in (*.exe) do copy /y "%%f" "%OUT%\MuTools-1.1.0-安装包.exe" >nul
)

echo.
echo ==================================================
echo  完成，产物在：%OUT%
echo ==================================================
dir /b "%OUT%"
echo.
pause
