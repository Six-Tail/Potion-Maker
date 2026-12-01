@echo off
rem ===== Potion Workshop - game launcher =====
rem Looks for the Godot engine next to the project first, then one folder up.
set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" set "GODOT=%~dp0..\Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0."
