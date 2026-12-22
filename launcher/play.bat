@echo off
rem One-click launcher: pulls the latest mafia game and starts it.
setlocal
set "REPO=%~dp0.."
cd /d "%REPO%"

call "%~dp0findgit.bat"
if not defined GIT (
  echo.
  echo Could not find or install Git. Starting the version you already have.
  goto skipupdate
)
echo Getting the latest version...
"%GIT%" fetch origin main
if errorlevel 1 (
  echo.
  echo Could not reach GitHub. Starting the version you already have.
) else (
  "%GIT%" checkout -f -B main origin/main
  "%GIT%" reset --hard origin/main
  "%GIT%" clean -fd -e .godot
)
:skipupdate
if defined GIT "%GIT%" rev-parse --short HEAD > "%REPO%\launcher\build.txt"
echo Build: & type "%REPO%\launcher\build.txt"

rem Find Godot: GODOT env var, PATH, then common folders.
set "GD=%GODOT%"
if defined GD if exist "%GD%" goto found
set "GD="
for %%P in (godot.exe godot4.exe) do (
  for /f "delims=" %%F in ('where %%P 2^>nul') do if not defined GD set "GD=%%F"
)
if defined GD goto found
for %%D in ("%USERPROFILE%\Desktop\AI" "%USERPROFILE%\Desktop" "%USERPROFILE%\Downloads" "%USERPROFILE%\Godot" "%ProgramFiles%\Godot" "%LOCALAPPDATA%\Programs\Godot") do (
  if exist %%D (
    for /f "delims=" %%F in ('dir /s /b "%%~D\Godot*.exe" 2^>nul ^| findstr /v /i "console"') do if not defined GD set "GD=%%F"
  )
)
:found
if not defined GD (
  echo.
  echo Could not find Godot. Tell Claude: "mafia launcher cannot find Godot".
  pause
  exit /b 1
)

if not exist "%REPO%\project.godot" (
  echo.
  echo The game is not in the repo yet. Try again after the builder pushes it.
  pause
  exit /b 1
)

echo Starting the game...
"%GD%" --headless --path "%REPO%" --import >nul 2>nul
start "" "%GD%" --path "%REPO%"
endlocal
