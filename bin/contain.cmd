@echo off
REM contain Windows cmd.exe launcher
REM Delegates to bin/contain.ps1 via pwsh (PowerShell 7+).
REM Usage: contain.cmd <command> [args]

pwsh -NoLogo -NonInteractive -File "%~dp0contain.ps1" %*
exit /b %ERRORLEVEL%
