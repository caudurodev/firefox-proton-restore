@echo off
rem ---------------------------------------------------------------------------
rem Double-click this file to install Proton Restore (Windows).
rem
rem It runs install.ps1, which finds your Firefox profile, asks once, copies the
rem theme and offers to restart Firefox. Nothing else on your PC is touched.
rem
rem To install without downloading anything first, run this in PowerShell:
rem   irm https://raw.githubusercontent.com/caudurodev/firefox-proton-restore/main/install.ps1 | iex
rem ---------------------------------------------------------------------------
setlocal
title Proton Restore

set "PS1=%~dp0install.ps1"
if not exist "%PS1%" (
  echo install.ps1 was not found next to this file.
  echo Download the whole Proton Restore folder, not just this .bat.
  echo.
  pause
  exit /b 1
)

powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
set "RC=%ERRORLEVEL%"

echo.
if not "%RC%"=="0" (
  echo The installer stopped before finishing. You can always install by hand:
  echo   1. about:config -^> toolkit.legacyUserProfileCustomizations.stylesheets = true
  echo   2. about:support -^> Open Profile Folder
  echo   3. copy the "chrome" folder from this download into that folder, then restart Firefox
  echo.
)
pause
exit /b %RC%