@echo off
rem One-time setup: puts a "Mafia Game" shortcut on the desktop.
set "PLAY=%~dp0play.bat"
set "NAME=Mafia Game"
powershell -NoProfile -Command "$s=(New-Object -ComObject WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop')+'\%NAME%.lnk'); $s.TargetPath='%PLAY%'; $s.WorkingDirectory='%~dp0'; $s.Save()"
echo.
echo Done! Double-click "%NAME%" on your desktop to play the latest version.
pause
