@echo off
setlocal
cd /d "%~dp0"
for /f "tokens=*" %%i in ('"%ProgramFiles(x86)%\Microsoft Visual Studio\Installer\vswhere.exe" -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath') do set "VS=%%i"
call "%VS%\Common7\Tools\VsDevCmd.bat" -arch=x64 -host_arch=x64 || exit /b 1
if not exist build mkdir build
if not exist dist mkdir dist
set "RAW=build\LibRaw-0.22.3"
set "PSModulePath=%SystemRoot%\System32\WindowsPowerShell\v1.0\Modules"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File prepare.ps1 || exit /b 1
set "CC=cl /nologo /W4 /O2 /EHsc /std:c++20 /utf-8 /DWIN32_LEAN_AND_MEAN /DUNICODE /D_UNICODE /MT /Fo:build\ /guard:cf"
%CC% /LD src\command.cpp /Fe:dist\RawCommand.dll /link /guard:cf /export:DllCanUnloadNow,PRIVATE /export:DllGetClassObject,PRIVATE /implib:build\command.lib ole32.lib shlwapi.lib uuid.lib || exit /b 1
%CC% /external:I%RAW% /external:W0 src\worker.cpp /Fe:dist\RawWorker.exe /link /guard:cf /manifest:embed /manifestinput:src\worker.manifest %RAW%\lib\libraw.lib user32.lib shlwapi.lib || exit /b 1
copy /y %RAW%\bin\libraw.dll dist\ >nul
copy /y %RAW%\LICENSE.LGPL dist\ >nul || exit /b 1
copy /y LICENSE.md dist\LICENSE >nul || exit /b 1
for /d %%d in ("%VCToolsRedistDir%x64\Microsoft.VC*.CRT") do set "CRT=%%d"
for %%f in (msvcp140 vcruntime140 vcruntime140_1) do copy /y "%CRT%\%%f.dll" dist\ >nul || exit /b 1
%CC% tests\invoke.cpp /Fe:build\invoke.exe /link ole32.lib shell32.lib shlwapi.lib uuid.lib || exit /b 1
copy /y %RAW%\COPYRIGHT dist\ >nul
makeappx pack /o /nv /d package /p dist\RawQuick.msix || exit /b 1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File sign.ps1 || exit /b 1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File installer\pack.ps1 || exit /b 1
