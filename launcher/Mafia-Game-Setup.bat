@echo off
title Mafia Game setup
setlocal
echo === Mafia Game setup (safe to run again any time) ===
echo.
set "GIT="
for /f "delims=" %%F in ('where git.exe 2^>nul') do if not defined GIT set "GIT=%%F"
if defined GIT goto gotgit
for %%F in ("%ProgramFiles%\Git\cmd\git.exe" "%ProgramFiles(x86)%\Git\cmd\git.exe" "%LOCALAPPDATA%\Programs\Git\cmd\git.exe") do if exist %%F if not defined GIT set "GIT=%%~F"
if defined GIT goto gotgit
for /d %%D in ("%LOCALAPPDATA%\GitHubDesktop\app-*") do if exist "%%D\resources\app\git\cmd\git.exe" set "GIT=%%D\resources\app\git\cmd\git.exe"
if defined GIT goto gotgit
echo Git is missing. Installing it now (a few minutes, click Yes if Windows asks)...
winget install --id Git.Git -e --source winget --silent --accept-package-agreements --accept-source-agreements
for %%F in ("%ProgramFiles%\Git\cmd\git.exe" "%LOCALAPPDATA%\Programs\Git\cmd\git.exe") do if exist %%F if not defined GIT set "GIT=%%~F"
:gotgit
if not defined GIT (
  echo.
  echo Could not install Git automatically. Please send Claude a photo of this window.
  pause
  exit /b 1
)
echo Using Git: %GIT%
set "BASE=%USERPROFILE%\Desktop\AI"
if not exist "%BASE%" set "BASE=%USERPROFILE%\AI"
if not exist "%BASE%" mkdir "%BASE%"
set "DIR=%BASE%\mafia-game"
echo Game folder: %DIR%
echo (If a GitHub sign-in window opens, sign in as owencutrone.)
echo.
if exist "%DIR%\.git" (
  "%GIT%" -C "%DIR%" fetch origin main
) else (
  "%GIT%" clone -b main https://github.com/owencutrone/mafia-game "%DIR%"
)
if not exist "%DIR%\launcher\setup.bat" (
  echo.
  echo Download failed. Please send Claude a photo of this window.
  pause
  exit /b 1
)
"%GIT%" -C "%DIR%" checkout -f -B main origin/main
"%GIT%" -C "%DIR%" reset --hard origin/main
call "%DIR%\launcher\setup.bat"
