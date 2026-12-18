#requires -Version 5.1
#
# Generates the Calamares branding images (logo, welcome, banner).
# The artwork itself lives in tools\make-branding.py (Python + Pillow).
# Run: powershell -ExecutionPolicy Bypass -File tools\make-branding.ps1
#
$ErrorActionPreference = 'Stop'
$generator = Join-Path $PSScriptRoot 'make-branding.py'
& python $generator calamares
if ($LASTEXITCODE -ne 0) { throw "python $generator calamares failed with exit code $LASTEXITCODE" }
Write-Host "Calamares branding updated in config\archiso\airootfs\usr\share\calamares\branding\xenos"
