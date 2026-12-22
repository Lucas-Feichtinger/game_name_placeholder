@echo off
rem Double-click to build the game for Windows and Mac. The two zips to hand out end up in build\.
setlocal
cd /d "%~dp0"
set NAME=game_name_placeholder
set ENGINE=tools\godot\Godot_v4.8-stable_win64
set WIN=build\%NAME%.zip
set MAC=build\%NAME%_mac.zip

if not exist "%ENGINE%.exe" set "WHY=%ENGINE%.exe is missing: get Godot 4.8 from godotengine.org" & goto failed
if not exist "%ENGINE%_console.exe" set "WHY=%ENGINE%_console.exe is missing: it comes with Godot 4.8" & goto failed
if not exist tools\godot\windows_release_x86_64.exe set "WHY=tools\godot\windows_release_x86_64.exe is missing: it is in Godot's 4.8 export templates" & goto failed
if not exist tools\godot\macos.zip set "WHY=tools\godot\macos.zip is missing: it is in Godot's 4.8 export templates" & goto failed
if not exist build mkdir build
rem The old files go first, so that a failed step can't pass off an old version as new.
for %%f in ("build\%NAME%.exe" "build\%NAME%.pck" "%WIN%" "%MAC%") do (
  if exist %%f del /q %%f
  if exist %%f set "WHY=%%~f is in use: close the game first" & goto failed
)

echo [1/3] Reading new pictures and files ...
"%ENGINE%_console.exe" --headless --path . --import >build\log.txt 2>&1
if errorlevel 1 set "WHY=Godot could not read the project, see build\log.txt" & goto failed

echo [2/3] Windows ...
"%ENGINE%_console.exe" --headless --path . --export-pack "Windows Desktop" "build\%NAME%.pck" >>build\log.txt 2>&1
if errorlevel 1 set "WHY=The Windows version failed, see build\log.txt" & goto failed
if not exist "build\%NAME%.pck" set "WHY=The Windows version failed, see build\log.txt" & goto failed
rem The release template, not the editor: smaller and quicker. It plays the .pck of the same name beside it.
copy /y tools\godot\windows_release_x86_64.exe "build\%NAME%.exe" >nul
if errorlevel 1 set "WHY=Could not copy the Windows program" & goto failed
powershell -NoProfile -Command "$ErrorActionPreference = 'Stop'; Compress-Archive -Force -Path 'build\%NAME%.exe', 'build\%NAME%.pck' -DestinationPath '%WIN%'"
if errorlevel 1 set "WHY=Could not pack the Windows zip" & goto failed

echo [3/3] Mac ...
"%ENGINE%_console.exe" --headless --path . --export-release "macOS" "%MAC%" >>build\log.txt 2>&1
if errorlevel 1 set "WHY=The Mac version failed, see build\log.txt" & goto failed
if not exist "%MAC%" set "WHY=The Mac version failed, see build\log.txt" & goto failed

echo.
echo Done:
echo   Windows: %WIN%
echo   Mac:     %MAC%
pause
exit /b 0

:failed
echo.
echo NOT BUILT. %WHY%
pause
exit /b 1
