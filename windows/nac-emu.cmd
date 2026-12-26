@echo off
rem SPDX-License-Identifier: GPL-3.0-or-later
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%~dp0nac-emu.ps1" %*
