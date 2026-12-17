# PowerShell 1-Click Script: Push Clock v2 to GitHub & Trigger Automatic IPA Build
$ErrorActionPreference = "Stop"

Set-Location $PSScriptRoot

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   CLOCK v2 - AUTO PUSH & BUILD .IPA" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

if (-not (Test-Path ".git")) {
    git init
    git branch -M main
}

if (-not (git config user.name)) {
    $gitName = Read-Host "Nhap ten Git cua ban (VD: ZIN)"
    if (-not $gitName) { $gitName = "ClockV2 Builder" }
    git config user.name $gitName
}

if (-not (git config user.email)) {
    $gitEmail = Read-Host "Nhap email GitHub cua ban"
    if (-not $gitEmail) { $gitEmail = "builder@clockv2.local" }
    git config user.email $gitEmail
}

git add .
$status = git status --porcelain
if ($status) {
    git commit -m "Build Clock v2 iOS Liquid Glass IPA"
}

$remoteUrl = git remote get-url origin 2>$null
if (-not $remoteUrl) {
    Write-Host ""
    Write-Host "Buoc 1: Tao 1 repository trong tren https://github.com/new (ten VD: ClockV2)" -ForegroundColor Yellow
    $remoteUrl = Read-Host "Dan link repo GitHub vao day (VD: https://github.com/tenban/ClockV2.git)"
    if (-not $remoteUrl) {
        Write-Host "Ban chua nhap link repo. Huy thao tac." -ForegroundColor Red
        exit 1
    }
    git remote add origin $remoteUrl
}

Write-Host ""
Write-Host "Dang day code len GitHub de server macOS tu dong build file ClockV2.ipa..." -ForegroundColor Green
git push -u origin main

$actionsUrl = ($remoteUrl -replace "\.git$", "") + "/actions"
Write-Host ""
Write-Host "THANH CONG! Hay mo trang Actions sau, cho ~3 phut roi tai file ClockV2-iOS-IPA:" -ForegroundColor Cyan
Write-Host $actionsUrl -ForegroundColor White
Start-Process $actionsUrl
