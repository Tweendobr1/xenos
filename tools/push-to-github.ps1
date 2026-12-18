param(
    [Parameter(Mandatory = $true)]
    [string]$RepoUrl
)

$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $root

# A fresh Windows Git may have no identity; keep the commit local to this repo.
if (-not (git config user.email)) { git config user.email "xenos@example.com" }
if (-not (git config user.name)) { git config user.name "XENos Builder" }

git init
git add -A

if (git status --porcelain) {
    git commit -m "XENos initial import"
} else {
    Write-Host "Nothing to commit (already up to date)."
}

git branch -M main

if (git remote get-url origin 2>$null) {
    git remote set-url origin $RepoUrl
} else {
    git remote add origin $RepoUrl
}

git push -u origin main

Write-Host ""
Write-Host "Pushed to $RepoUrl"
Write-Host "Next: GitHub -> Actions -> Build ISO -> Run workflow"
Write-Host "Then download the 'xenos-iso' artifact and unzip it."
