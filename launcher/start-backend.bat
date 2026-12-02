@echo off
setlocal
cd /d "%~dp0"
title Smart Tourism Navigation - Backend

echo ============================================================
echo   Smart Tourism Navigation - Backend Launcher
echo   (Chinese user guide: the .txt file in this folder)
echo ============================================================
echo.

set "BACKEND=%~dp0backend"
set "PY=%BACKEND%\.venv\Scripts\python.exe"

rem ---- Pick a Python compatible with OR-Tools 9.x (3.11-3.14) ----
set "PYCMD="
where py >nul 2>nul
if not errorlevel 1 (
  for %%V in (3.14 3.13 3.12 3.11) do (
    if not defined PYCMD (
      py -%%V -c "import sys" >nul 2>nul
      if not errorlevel 1 set "PYCMD=py -%%V"
    )
  )
)
if not defined PYCMD (
  where python >nul 2>nul
  if errorlevel 1 (
    echo [ERROR] Python not found.
    echo Please install Python 3.12 or 3.13 from https://www.python.org/downloads/
    echo and tick "Add python.exe to PATH" during installation.
    echo.
    pause
    exit /b 1
  )
  set "PYCMD=python"
)

rem ---- Reject Python 3.15+ (OR-Tools 9.x has no wheels for it) ----
%PYCMD% -c "import sys; sys.exit(0 if sys.version_info < (3,15) else 1)" >nul 2>nul
if errorlevel 1 (
  echo [ERROR] Python 3.15 or newer is not supported by OR-Tools 9.x.
  echo Please install Python 3.12 or 3.13, then run this launcher again.
  echo   https://www.python.org/downloads/
  echo.
  pause
  exit /b 1
)

rem ---- Recreate an incompatible existing venv (3.15 / OR-Tools 10) ----
if exist "%PY%" (
  "%PY%" -c "import sys; import ortools; sys.exit(0 if sys.version_info < (3,15) and str(getattr(ortools,'__version__','0')).split('.')[0] != '10' else 1)" >nul 2>nul
  if errorlevel 1 (
    echo [WARN] Existing environment is incompatible. Recreating...
    rmdir /s /q "%BACKEND%\.venv"
  )
)

if not exist "%PY%" (
  echo [1/3] First run: creating Python environment...
  %PYCMD% -m venv "%BACKEND%\.venv"
  if errorlevel 1 ( echo [ERROR] Failed to create venv. & pause & exit /b 1 )
  echo [2/3] Installing packages ^(needs internet, may take several minutes^)...
  "%PY%" -m pip install --upgrade pip
  "%PY%" -m pip install -r "%BACKEND%\requirements.txt"
  if errorlevel 1 (
    echo [ERROR] Package installation failed. Check your network and retry.
    pause
    exit /b 1
  )
)

if not exist "%BACKEND%\.env" copy /Y "%BACKEND%\.env.example" "%BACKEND%\.env" >nul

echo [3/3] Starting backend at http://0.0.0.0:8000  (LAN IP also works)
echo       Keep this window OPEN while using the app. Press Ctrl+C to stop.
echo       On the phone, set the server address to this PC's LAN IP.
echo.
pushd "%BACKEND%"
"%PY%" -m uvicorn app.main:app --host 0.0.0.0 --port 8000
popd
echo.
echo Backend stopped.
pause
