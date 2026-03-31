# Track Bus KA-5000 - Quick Guide

## ✅ System Status
- **Backend Server**: Running on port 3000 ✅
- **Flutter App**: Starting on Chrome ✅
- **Database**: Connected ✅
- **Test Data**: Ready ✅

## 🚌 Bus Information
- **Bus Number**: KA-5000
- **Bus ID**: 20767
- **Current Location**: Bangalore, Karnataka
- **Latitude**: 12.9716°N
- **Longitude**: 77.5946°E
- **Crowd Level**: MEDIUM
- **Next Stop**: Central Station

## 📱 How to Track KA-5000

### Step 1: Login to User App
- Open the Flutter app (Chrome browser)
- Select "User" login
- Username: `testuser`
- Password: `user123`

### Step 2: Go to Track Bus
- Click "Track a Bus"
- Enter bus number: `KA-5000` or `20767`
- Click "Search"

### Step 3: View Live Location
- The map will show the bus at:
  - **Latitude**: 12.9716
  - **Longitude**: 77.5946 (Bangalore)
- **Live Location Card** will display:
  - Current coordinates
  - Distance from your location
  - Crowd level: MEDIUM
  - Next stop: Central Station

## 🔄 Real-Time Updates
- Location updates every 5 seconds
- When a driver starts a trip, real GPS coordinates will be streamed
- Currently using test data (hardcoded coordinates)

## 🔗 API Endpoints
- **Track Bus**: `GET /api/location/trackBus/KA-5000`
- **All Live Buses**: `GET /api/location/allBusesLive`
- **Update Location** (Driver): `POST /api/location/updateLocation`
- **Update Status** (Driver): `POST /api/location/updateStatus`

## 📍 Test Data
Bus KA-5000 (20767):
```
{
  "bus_no": "20767",
  "bus_number": "KA-5000",
  "latitude": "12.97160000",
  "longitude": "77.59460000",
  "crowd_level": "MEDIUM",
  "next_stop": "Central Station",
  "updated_at": "2026-02-04T14:28:00.000Z"
}
```

## ✨ Features Working
✅ User login
✅ Bus search
✅ Live location display on map
✅ Real-time updates (5 second polling)
✅ Distance calculation (Haversine formula)
✅ Crowd level display
✅ Next stop information

## 🎯 Next Steps
1. Start a driver trip to stream real GPS coordinates
2. Deploy to cloud database
3. Deploy backend to Render.com
4. Test with real drivers on mobile devices

---

**Status**: 🟢 Ready to track KA-5000
