# KSRTC Smart Transportation System - Installation Script

Write-Host "===============================================" -ForegroundColor Cyan
Write-Host "KSRTC Smart Transportation System" -ForegroundColor Cyan
Write-Host "Installation & Setup" -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# Check if Flutter is installed
Write-Host "Checking Flutter installation..." -ForegroundColor Yellow
$flutterVersion = flutter --version 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Flutter is not installed!" -ForegroundColor Red
    Write-Host "Please install Flutter from: https://flutter.dev/docs/get-started/install" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Flutter is installed" -ForegroundColor Green

# Check Flutter doctor
Write-Host "`nRunning Flutter doctor..." -ForegroundColor Yellow
flutter doctor

# Clean previous builds
Write-Host "`nCleaning previous builds..." -ForegroundColor Yellow
flutter clean
Write-Host "✓ Clean complete" -ForegroundColor Green

# Get dependencies
Write-Host "`nInstalling dependencies..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -eq 0) {
    Write-Host "✓ Dependencies installed successfully" -ForegroundColor Green
} else {
    Write-Host "ERROR: Failed to install dependencies" -ForegroundColor Red
    exit 1
}

# Check for connected devices
Write-Host "`nChecking for connected devices..." -ForegroundColor Yellow
$devices = flutter devices
Write-Host $devices

# Offer to run the app
Write-Host "`n===============================================" -ForegroundColor Cyan
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor Yellow
Write-Host "1. Setup MySQL database (see SETUP_GUIDE.md)" -ForegroundColor White
Write-Host "2. Configure Google Maps API key in AndroidManifest.xml" -ForegroundColor White
Write-Host "3. Connect an Android device or start an emulator" -ForegroundColor White
Write-Host "4. Run: flutter run" -ForegroundColor White
Write-Host ""

$runApp = Read-Host "Would you like to run the app now? (y/n)"
if ($runApp -eq 'y' -or $runApp -eq 'Y') {
    Write-Host "`nStarting the application..." -ForegroundColor Yellow
    flutter run
}

Write-Host "`nInstallation script complete!" -ForegroundColor Green
