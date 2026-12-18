#requires -Version 5.1
#
# Generates the XENos desktop wallpaper and GRUB background.
# The artwork itself lives in tools\make-branding.py (Python + Pillow).
# Run: powershell -ExecutionPolicy Bypass -File tools\make-art.ps1
#
$ErrorActionPreference = 'Stop'
$generator = Join-Path $PSScriptRoot 'make-branding.py'
& python $generator art
if ($LASTEXITCODE -ne 0) { throw "python $generator art failed with exit code $LASTEXITCODE" }
Write-Host "Artwork updated in config\art"
