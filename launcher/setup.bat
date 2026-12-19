@echo off
rem One-time setup: puts a "Mafia Game" shortcut on the desktop (and tells you where).
setlocal
set "PLAY=%~dp0play.bat"
set "NAME=Mafia Game"
echo Game folder: %~dp0..
echo.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='%PLAY%'; $w=New-Object -ComObject WScript.Shell; $dirs=@([Environment]::GetFolderPath('Desktop'), \"$env:USERPROFILE\Desktop\", \"$env:OneDrive\Desktop\", \"$env:PUBLIC\Desktop\") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique; foreach($d in $dirs){ try { $s=$w.CreateShortcut(\"$d\%NAME%.lnk\"); $s.TargetPath=$p; $s.WorkingDirectory=Split-Path $p; $s.Save(); Write-Host \"Shortcut made: $d\%NAME%.lnk\" } catch { Write-Host \"Could not write to $d\" } }"
echo.
echo If you don't see "%NAME%" on your desktop, open the "launcher" folder
echo inside the game folder above and double-click play.bat instead.
echo.
pause
