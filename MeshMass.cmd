@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0MeshMass.ps1" %*
