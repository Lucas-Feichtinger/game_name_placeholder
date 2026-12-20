@echo off
rem Double-click to rebuild the game into build\ (game_name_placeholder.exe + .pck) and build\game_name_placeholder.zip.
cd /d "%~dp0"
if not exist build mkdir build
"tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-pack "Windows Desktop" build\game_name_placeholder.pck
copy /y "tools\godot\Godot_v4.8-stable_win64.exe" build\game_name_placeholder.exe >nul
powershell -NoProfile -Command "Compress-Archive -Force -Path build\game_name_placeholder.exe, build\game_name_placeholder.pck -DestinationPath build\game_name_placeholder.zip"
echo Built: build\game_name_placeholder.exe
rem Mac: needs macos.zip from Godot's official 4.8 export templates in tools\godot.
if exist tools\godot\macos.zip (
  "tools\godot\Godot_v4.8-stable_win64_console.exe" --headless --path . --export-release "macOS" build\game_name_placeholder_mac.zip && echo Built: build\game_name_placeholder_mac.zip
) else echo No Mac build: tools\godot\macos.zip is missing

