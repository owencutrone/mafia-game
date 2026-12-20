@echo off
rem Sets GIT to a working git.exe (or leaves it empty). Call with: call findgit.bat
set "GIT="
for /f "delims=" %%F in ('where git.exe 2^>nul') do if not defined GIT set "GIT=%%F"
if defined GIT goto :eof
for %%F in ("%ProgramFiles%\Git\cmd\git.exe" "%ProgramFiles(x86)%\Git\cmd\git.exe" "%LOCALAPPDATA%\Programs\Git\cmd\git.exe") do if exist %%F if not defined GIT set "GIT=%%~F"
if defined GIT goto :eof
for /d %%D in ("%LOCALAPPDATA%\GitHubDesktop\app-*") do if exist "%%D\resources\app\git\cmd\git.exe" set "GIT=%%D\resources\app\git\cmd\git.exe"
if defined GIT goto :eof
echo Git is missing. Installing it now (a few minutes, click Yes if Windows asks)...
winget install --id Git.Git -e --source winget --silent --accept-package-agreements --accept-source-agreements
for %%F in ("%ProgramFiles%\Git\cmd\git.exe" "%LOCALAPPDATA%\Programs\Git\cmd\git.exe") do if exist %%F if not defined GIT set "GIT=%%~F"
