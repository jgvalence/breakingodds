@echo off
setlocal

if defined GODOT_EXE if exist "%GODOT_EXE%" goto run

set "GODOT_WINGET_DIR=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe"

for %%F in ("%GODOT_WINGET_DIR%\Godot_v*-stable_win64_console.exe") do (
    if exist "%%~fF" (
        set "GODOT_EXE=%%~fF"
        goto run
    )
)

for %%F in ("%GODOT_WINGET_DIR%\Godot_v*-stable_win64.exe") do (
    if exist "%%~fF" (
        set "GODOT_EXE=%%~fF"
        goto run
    )
)

echo Godot executable not found.
echo Set GODOT_EXE or install Godot with winget.
exit /b 1

:run
"%GODOT_EXE%" %*
exit /b %ERRORLEVEL%
