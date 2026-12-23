@echo off
rem One-time setup: puts a "Santo Perro" shortcut on the desktop (and tells you where).
setlocal
set "PLAY=%~dp0play.bat"
set "NAME=Santo Perro"
echo Game folder: %~dp0..
echo.
del "%USERPROFILE%\Desktop\Mafia Game.lnk" 2>nul
del "%OneDrive%\Desktop\Mafia Game.lnk" 2>nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p='%PLAY%'; $w=New-Object -ComObject WScript.Shell; $dirs=@([Environment]::GetFolderPath('Desktop'), \"$env:USERPROFILE\Desktop\", \"$env:OneDrive\Desktop\", \"$env:PUBLIC\Desktop\") | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique; foreach($d in $dirs){ try { $s=$w.CreateShortcut(\"$d\%NAME%.lnk\"); $s.TargetPath=$p; $s.WorkingDirectory=Split-Path $p; $s.Save(); Write-Host \"Shortcut made: $d\%NAME%.lnk\" } catch { Write-Host \"Could not write to $d\" } }"
echo.
echo If you don't see "%NAME%" on your desktop, open the "launcher" folder
echo inside the game folder above and double-click play.bat instead.
echo.
pause
