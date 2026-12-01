@echo off
rem ===== Potion Workshop - open in Godot editor =====
set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%~dp0..\Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --editor --path "%~dp0."
