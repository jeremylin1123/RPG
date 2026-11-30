@echo off
rem Opens the map editor. Set GODOT to use another Godot 4.7+ executable.
setlocal
if not defined GODOT set "GODOT=C:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  echo Godot not found: %GODOT%
  pause
  exit /b 1
)
cd /d "%~dp0"
if not exist ".godot\imported" (
  echo First start: importing assets...
  "%GODOT%" --headless --editor --path . --import
)
set ENABLE_LEVEL_EDITOR=true
set LEVEL_EDITOR_OPEN=true
"%GODOT%" --path . --maximized
if errorlevel 1 pause
