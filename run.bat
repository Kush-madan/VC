@echo off
REM ============================================================
REM  Volunteer Connect - Run Script
REM  Double-click this file to launch the Flutter app
REM ============================================================

setlocal

REM --- Locate Flutter ---
set "FLUTTER_SDK=C:\Users\Jai\Desktop\flutter_windows_3.41.6-stable\flutter"
set "FLUTTER_BIN=%FLUTTER_SDK%\bin\flutter.bat"

if not exist "%FLUTTER_BIN%" (
    echo Flutter SDK not found at: %FLUTTER_SDK%
    echo Trying flutter on PATH...
    where flutter >nul 2>&1
    if errorlevel 1 (
        echo.
        echo ERROR: Flutter is not installed or not on PATH.
        echo Please install Flutter or update FLUTTER_SDK in this script.
        pause
        exit /b 1
    )
    set "FLUTTER_BIN=flutter"
)

REM --- Move into project directory ---
cd /d "%~dp0"

echo ==========================================
echo  Volunteer Connect - Starting...
echo ==========================================
echo.

echo [1/3] Checking Flutter installation...
"%FLUTTER_BIN%" --version
if errorlevel 1 goto :error
echo.

echo [2/3] Fetching dependencies (flutter pub get)...
"%FLUTTER_BIN%" pub get
if errorlevel 1 goto :error
echo.

echo [3/3] Launching the app...
echo When prompted, choose your target device:
echo   1 = Windows desktop (recommended, fastest)
echo   2 = Chrome (web)
echo   Or any connected Android device
echo.
"%FLUTTER_BIN%" run

goto :end

:error
echo.
echo ==========================================
echo  Something went wrong. See the error above.
echo ==========================================
pause
exit /b 1

:end
echo.
pause
endlocal
