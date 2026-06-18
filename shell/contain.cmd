@echo off
REM Lazy loader for interactive cmd.exe sessions.
REM
REM Usage:
REM   call C:\path\to\contain\shell\contain.cmd
REM
REM This defines a DOSKEY macro for the current cmd.exe session only.

set "CONTAIN_ROOT=%~dp0.."
doskey contain=pwsh -NoLogo -NoProfile -File "%CONTAIN_ROOT%\bin\contain.ps1" $*
doskey contain-root=echo %CONTAIN_ROOT%
echo contain lazy loader loaded for this cmd.exe session.
