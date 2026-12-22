@echo off
rem One-click launcher: pulls the latest mafia game and starts it.
setlocal
set "REPO=%~dp0.."
cd /d "%REPO%"

echo Getting the latest version...
git pull --ff-only origin main
if errorlevel 1 (
  echo.
  echo Could not update. Starting the version you already have.
)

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
rem Import any new sounds/images first (fast when nothing changed), so nothing is silent or missing.
"%GD%" --headless --import --path "%REPO%" >nul 2>&1
start "" "%GD%" --path "%REPO%"
endlocal
