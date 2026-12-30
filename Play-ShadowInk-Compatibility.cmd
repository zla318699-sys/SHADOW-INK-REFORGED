@echo off
setlocal enabledelayedexpansion

set "GODOT_EXE=D:\SHADOW-INK\Phase-1\Engine\Godot_v4.8-stable_win64.exe"
set "PROJECT_PATH=%~dp0."
set "LOG_DIR=%~dp0evidence"
set "LOG_FILE=%LOG_DIR%\launch-error.log"

if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

if not exist "%GODOT_EXE%" (
    echo [%DATE% %TIME%] ERROR: Godot executable not found at "%GODOT_EXE%" >> "%LOG_FILE%"
    echo ERROR: Godot executable not found at "%GODOT_EXE%"
    exit /b 1
)

"%GODOT_EXE%" --path "%PROJECT_PATH%" --rendering-method gl_compatibility %* 2>> "%LOG_FILE%"
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo [%DATE% %TIME%] ERROR: SHADOW INK [gl_compatibility] exited with code %EXIT_CODE% >> "%LOG_FILE%"
)

exit /b %EXIT_CODE%
