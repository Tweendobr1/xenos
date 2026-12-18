#requires -Version 5.1
#
# Generates the transparent logo for the XENos Plymouth splash.
# The artwork itself lives in tools\make-branding.py (Python + Pillow).
# Run: powershell -ExecutionPolicy Bypass -File tools\make-plymouth.ps1
#
$ErrorActionPreference = 'Stop'
$generator = Join-Path $PSScriptRoot 'make-branding.py'
& python $generator plymouth
if ($LASTEXITCODE -ne 0) { throw "python $generator plymouth failed with exit code $LASTEXITCODE" }
Write-Host "Plymouth logo updated in config\plymouth"
