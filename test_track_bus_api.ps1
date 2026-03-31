# Test Track Bus API endpoints
Write-Host "=== Testing Bus Tracking API ===" -ForegroundColor Cyan

# Health check
Write-Host "`n1. Health Check" -ForegroundColor Yellow
$health = Invoke-WebRequest -Uri "http://localhost:3000/api/health" -UseBasicParsing
$healthData = $health.Content | ConvertFrom-Json
Write-Host "Status: $($healthData.status)" -ForegroundColor Green
Write-Host "Response: $($health.Content)"

# Test live-location endpoint for KA-5000
Write-Host "`n2. Live Location for KA-5000" -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "http://localhost:3000/api/bus-tracking/live-location/KA-5000" -UseBasicParsing
    $data = $response.Content | ConvertFrom-Json
    Write-Host "Response: $($response.Content)" -ForegroundColor Green
    
    if ($data.success) {
        $busData = $data.data
        Write-Host "`nBus Details:" -ForegroundColor Cyan
        Write-Host "  Bus Number: $($busData.bus_number)"
        Write-Host "  Latitude: $($busData.latitude) (Type: $($busData.latitude.GetType().Name))"
        Write-Host "  Longitude: $($busData.longitude) (Type: $($busData.longitude.GetType().Name))"
        Write-Host "  Driver: $($busData.driver_name)"
        Write-Host "  Status: $($busData.status)"
        Write-Host "  Crowd Level: $($busData.crowd_level)"
        Write-Host "  Next Stop: $($busData.next_stop)"
        Write-Host "  Last Update: $($busData.last_location_update)"
    }
} catch {
    Write-Host "Error: $($_)" -ForegroundColor Red
}

# Test different bus numbers
Write-Host "`n3. Testing other bus numbers" -ForegroundColor Yellow
$buses = @("KA-5001", "KA-5002", "KA-5003")
foreach ($bus in $buses) {
    try {
        $response = Invoke-WebRequest -Uri "http://localhost:3000/api/bus-tracking/live-location/$bus" -UseBasicParsing
        $data = $response.Content | ConvertFrom-Json
        if ($data.success) {
            Write-Host "$bus: ✓ Found - Lat: $($data.data.latitude), Lng: $($data.data.longitude)" -ForegroundColor Green
        } else {
            Write-Host "$bus: ✗ Error - $($data.error)" -ForegroundColor Red
        }
    } catch {
        Write-Host "$bus: ✗ Exception - $($_)" -ForegroundColor Red
    }
}

Write-Host "`n=== Test Complete ===" -ForegroundColor Cyan
