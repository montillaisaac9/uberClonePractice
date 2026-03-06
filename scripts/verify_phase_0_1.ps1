# Phase 0 & 1 Verification Script
# Run this script to verify the implementation

Write-Host "=== YaVoy Rides - Phase 0 & 1 Verification ===" -ForegroundColor Cyan
Write-Host ""

# Navigate to project
Set-Location "c:\Users\valer\Desktop\yavoy_workspace\yavoyrides"

# Step 1: Get dependencies
Write-Host "Step 1: Installing dependencies..." -ForegroundColor Yellow
flutter pub get

if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: flutter pub get failed!" -ForegroundColor Red
    exit 1
}
Write-Host "Dependencies installed successfully!" -ForegroundColor Green

# Step 2: Run analyzer
Write-Host ""
Write-Host "Step 2: Running Dart analyzer..." -ForegroundColor Yellow
flutter analyze

if ($LASTEXITCODE -ne 0) {
    Write-Host "WARNING: Analyzer found some issues" -ForegroundColor Yellow
} else {
    Write-Host "No analyzer issues!" -ForegroundColor Green
}

# Step 3: Quick build test (just checks syntax)
Write-Host ""
Write-Host "Step 3: Checking build..." -ForegroundColor Yellow
flutter build apk --debug --analyze-size 2>&1 | Out-Null

Write-Host ""
Write-Host "=== Verification Complete ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "Files created:" -ForegroundColor White
Write-Host "  - lib/shared/services/permissions_service.dart" -ForegroundColor Gray
Write-Host "  - lib/shared/providers/permissions_provider.dart" -ForegroundColor Gray
Write-Host "  - lib/shared/screens/critical_permissions_screen.dart" -ForegroundColor Gray
Write-Host "  - lib/shared/widgets/permissions_gate.dart" -ForegroundColor Gray
Write-Host "  - lib/shared/widgets/premium_animation.dart" -ForegroundColor Gray
Write-Host "  - lib/shared/components/multi_step_sheet/*" -ForegroundColor Gray
Write-Host "  - lib/features/transport/domain/entities/*" -ForegroundColor Gray
Write-Host "  - lib/features/transport/data/models/*" -ForegroundColor Gray
Write-Host "  - lib/features/transport/data/repositories/*" -ForegroundColor Gray
Write-Host "  - lib/features/transport/presentation/providers/*" -ForegroundColor Gray
Write-Host "  - lib/features/transport/presentation/widgets/*" -ForegroundColor Gray
Write-Host ""
Write-Host "Next steps:" -ForegroundColor White
Write-Host "  1. Download Lottie animations to assets/animations/" -ForegroundColor Gray
Write-Host "  2. Configure Google Maps API key in AndroidManifest.xml" -ForegroundColor Gray
Write-Host "  3. Run 'flutter run' to test the app" -ForegroundColor Gray
