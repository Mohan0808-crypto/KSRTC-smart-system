# 🚀 Real-World Bus Tracking - Complete Setup Guide

Complete step-by-step guide to implement real-world bus tracking with Google Maps, live updates, and geolocation.

---

## Overview

Your bus tracking app will have these features:

```
┌─────────────────────────────────────────────────┐
│  USER ROLES:                                    │
│  • User      → Track buses, find nearby stops   │
│  • Driver    → Manage assigned trips            │
│  • Depot     → Monitor fleet                    │
│  • Admin     → System-wide management           │
└─────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────┐
│  KEY FEATURES:                                  │
│  ✅ Track bus by number plate                  │
│  ✅ Show on Google Maps in real-time           │
│  ✅ Draw route polyline                        │
│  ✅ Show origin/destination markers            │
│  ✅ Find nearby stops & depots                 │
│  ✅ User location tracking                     │
│  ✅ Secure authentication & logout             │
│  ✅ Real-time WebSocket updates               │
│  ✅ Geolocation with reverse geocoding        │
└─────────────────────────────────────────────────┘
```

---

## Phase 1: Database Setup (5 minutes)

### Step 1: Run Migration

```bash
cd backend
node migrations/add-tracking-columns.js
```

**Expected Output:**
```
1️⃣  Checking buses table...
   ✅ GPS columns already exist in buses table
2️⃣  Checking bus_stops table...
   ✅ bus_stops table already exists
3️⃣  Checking route_stops table...
   ✅ route_stops table already exists
4️⃣  Checking depots table...
   ✅ Coordinates already exist in depots table
5️⃣  Checking active_trips table...
   ✅ active_trips table already exists
✅ Migration completed successfully!
```

### Step 2: Verify Database Tables

```sql
-- Check if tables have required columns
SELECT * FROM INFORMATION_SCHEMA.COLUMNS 
WHERE TABLE_NAME IN ('buses', 'bus_stops', 'depots', 'route_stops', 'active_trips')
ORDER BY TABLE_NAME;

-- Verify bus_stops has data
SELECT COUNT(*) FROM bus_stops WHERE is_active = 1;

-- Verify depots has coordinates
SELECT id, depot_name, latitude, longitude FROM depots LIMIT 5;

-- Verify route_stops has stops
SELECT COUNT(*) FROM route_stops;
```

---

## Phase 2: Backend API Setup (10 minutes)

### Step 1: Verify Routes Registration

**File: `backend/app.js`**

```javascript
// Add these routes if not already present:

const trackingRoutes = require('./routes/tracking');
const authRoutes = require('./routes/auth');

app.use('/api', trackingRoutes);
app.use('/api/auth', authRoutes);

// Or if already registered:
app.use('/api/tracking', trackingRoutes); // then endpoints are /api/tracking/buses/track
app.use('/api', authRoutes); // auth endpoints are /api/auth/login, /api/auth/logout
```

### Step 2: Test Endpoints with curl

**Test 1: Track Bus by Number Plate**
```bash
curl -X GET "http://localhost:3000/api/buses/track?number_plate=KA-5000" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json"
```

**Expected Response:**
```json
{
  "success": true,
  "trip": {
    "id": 100,
    "bus_number": "KA-5000",
    "is_active": true,
    "current_lat": 12.9716,
    "current_lng": 77.5946,
    "crowd_level": 65,
    "route_stops": [
      {
        "stop_name": "Central Station",
        "order": 1,
        "lat": 12.9716,
        "lng": 77.5946
      }
    ]
  }
}
```

**Test 2: Nearby Stops**
```bash
curl -X GET "http://localhost:3000/api/nearby/stops?lat=12.9716&lng=77.5946&radius=5" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

**Test 3: Nearby Depots**
```bash
curl -X GET "http://localhost:3000/api/nearby/depots?lat=12.9716&lng=77.5946&radius=5" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

**Test 4: Logout**
```bash
curl -X POST "http://localhost:3000/api/auth/logout" \
  -H "Authorization: Bearer YOUR_TOKEN"
```

### Step 3: Verify WebSocket Connection

You can test WebSocket later once frontend is ready:
```bash
# Will implement after frontend is ready
```

---

## Phase 3: Frontend Setup (5 minutes)

### Step 1: Install Dependencies

```bash
cd your_flutter_project

flutter pub add http
flutter pub add google_maps_flutter
flutter pub add geolocator
flutter pub add web_socket_channel
flutter pub add shared_preferences
flutter pub add flutter_secure_storage
```

### Step 2: Configure Android Permissions

**File: `android/app/src/main/AndroidManifest.xml`**

```xml
<manifest ...>
    <!-- Location permissions -->
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
    
    <!-- Internet for maps and API -->
    <uses-permission android:name="android.permission.INTERNET" />
    
    <application ...>
        <!-- Google Maps API Key -->
        <meta-data
            android:name="com.google.android.geo.API_KEY"
            android:value="YOUR_GOOGLE_MAPS_API_KEY" />
    </application>
</manifest>
```

### Step 3: Configure iOS Permissions

**File: `ios/Runner/Info.plist`**

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>This app needs your location to show nearby buses</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>This app needs your location for tracking</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>This app needs your location for background tracking</string>
```

### Step 4: Create Services

Copy `ApiService` from [USER_TRACKING_IMPLEMENTATION_GUIDE.md](USER_TRACKING_IMPLEMENTATION_GUIDE.md):
```bash
lib/services/api_service.dart
lib/services/auth_service.dart
```

### Step 5: Create Models

Copy all models from [USER_TRACKING_IMPLEMENTATION_GUIDE.md](USER_TRACKING_IMPLEMENTATION_GUIDE.md):
```bash
lib/models/bus_tracking_model.dart
```

### Step 6: Create Screens

Create all screens:
```bash
lib/screens/auth/login_screen.dart
lib/screens/user/track_bus_screen.dart
lib/screens/user/nearby_stops_screen.dart
lib/screens/common/profile_screen.dart
lib/screens/common/home_screen.dart
```

---

## Phase 4: Frontend Implementation (30 minutes)

### Step 1: Create Main App Widget

**File: `lib/main.dart`**

```dart
import 'package:flutter/material.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/common/home_screen.dart';
import 'screens/user/track_bus_screen.dart';
import 'screens/user/nearby_stops_screen.dart';
import 'screens/common/profile_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bus Tracking',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const AuthWrapper(),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const HomeScreen(),
        '/track-bus': (context) => const TrackBusScreen(),
        '/nearby': (context) => const NearbyStopsScreen(),
        '/profile': (context) => const ProfileScreen(),
      },
    );
  }
}

// ============================================
// AUTH WRAPPER
// ============================================

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: AuthService.isLoggedIn(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == true) {
          return const HomeScreen();
        } else {
          return const LoginScreen();
        }
      },
    );
  }
}
```

### Step 2: Implement LoginScreen

Copy from [USER_TRACKING_IMPLEMENTATION_GUIDE.md](USER_TRACKING_IMPLEMENTATION_GUIDE.md)

### Step 3: Implement TrackBusScreen

Copy from [REALWORLD_BUS_TRACKING_IMPLEMENTATION.md](REALWORLD_BUS_TRACKING_IMPLEMENTATION.md)

### Step 4: Implement NearbyStopsScreen

Copy from [REALWORLD_BUS_TRACKING_IMPLEMENTATION.md](REALWORLD_BUS_TRACKING_IMPLEMENTATION.md)

### Step 5: Implement ProfileScreen

Copy from [REALWORLD_BUS_TRACKING_IMPLEMENTATION.md](REALWORLD_BUS_TRACKING_IMPLEMENTATION.md)

---

## Phase 5: Testing (15 minutes)

### Test 1: Login/Logout Flow

```
1. Start app
2. See login screen with 4 roles
3. Select "User" role
4. Enter: username=user1, password=password123
5. Click Login
6. Should see home screen
7. Tap Profile icon
8. Tap Logout button
9. Confirm logout
10. Should redirect to login screen
```

### Test 2: Track Bus by Number Plate

```
1. Login as User
2. Tap "Track Bus"
3. Enter bus number plate (e.g., KA-5000)
4. Tap Search
5. If bus active:
   - See map with bus location
   - See markers for origin/destination
   - See route polyline
   - See bus info panel
6. If bus not active:
   - See message: "Bus not started yet"
```

### Test 3: Real-Time Updates

```
1. While tracking bus
2. Check every 5-10 seconds
3. Bus location should update
4. Speed should update
5. Crowd level should update
```

### Test 4: Nearby Stops

```
1. Login as User
2. Tap "Nearby Stops & Depots"
3. Grant location permission
4. Should center map on your location
5. Should show:
   - Blue marker for your location
   - Green markers for nearby stops
   - Red markers for nearby depots
6. Adjust radius slider
7. List should update dynamically
```

### Test 5: Map Interactions

```
1. Pan map around
2. Map should fetch new nearby data
3. Zoom in/out
4. Markers should remain visible
5. No crashes during interactions
```

---

## Phase 6: Troubleshooting

### Issue: API Returns 401 Unauthorized

**Solution:**
```dart
// Check if token is being sent
String? token = await AuthService.getToken();
print('Token: $token');

// Re-login if token invalid
if (token == null) {
  Navigator.pushReplacementNamed(context, '/login');
}
```

### Issue: Map Not Showing

**Solution:**
```
1. Verify Google Maps API key in AndroidManifest.xml
2. Check if permissions granted in settings
3. Verify internet connection
4. Restart app
```

### Issue: Location Permission Denied

**Solution:**
```
1. Go to Settings → App Permissions
2. Enable Location for the app
3. Restart app
4. Grant permission when prompted
```

### Issue: WebSocket Not Connecting

**Solution:**
```dart
// Verify WebSocket URL in code
_wsChannel = WebSocketChannel.connect(
  Uri.parse('ws://localhost:3000/api/ws/track/$tripId'),
);

// Check if backend WebSocket server is running
// Verify firewall allows WebSocket (port 3000)
```

### Issue: Bus Location Not Updating

**Solution:**
1. Verify driver started the trip in backend
2. Check if trip status is 'STARTED'
3. Verify GPS data in `active_trips` table
4. Check WebSocket connection

---

## Phase 7: Performance Optimization

### 1. Reduce API Calls

```dart
// Implement caching
class CachedApiService {
  static final Map<String, CacheEntry> _cache = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  static Future<Map<String, dynamic>> getCached(String key) async {
    if (_cache.containsKey(key)) {
      final entry = _cache[key]!;
      if (DateTime.now().difference(entry.timestamp) < _cacheDuration) {
        return entry.data;
      }
    }
    return {};
  }
}

class CacheEntry {
  final Map<String, dynamic> data;
  final DateTime timestamp;
  CacheEntry(this.data, this.timestamp);
}
```

### 2. Optimize Location Updates

```dart
// Don't update map on every WebSocket message
// Batch updates every 1 second instead

Timer? _updateTimer;

void _setupWebSocket() {
  _wsChannel.stream.listen((message) {
    _updateMarker(jsonDecode(message));
    
    // Batch map update
    _updateTimer?.cancel();
    _updateTimer = Timer(Duration(seconds: 1), () {
      setState(() {}); // Single setState
    });
  });
}
```

### 3. Database Optimization

```sql
-- Add indexes for frequently queried columns
CREATE INDEX idx_number_plate ON buses(number_plate);
CREATE INDEX idx_status ON active_trips(status);
CREATE INDEX idx_driver_id ON active_trips(driver_id);
CREATE INDEX idx_location ON active_trips(current_lat, current_lng);

-- Run ANALYZE to update statistics
ANALYZE TABLE buses;
ANALYZE TABLE active_trips;
ANALYZE TABLE route_stops;
```

---

## Deployment Checklist

- [ ] Database migration completed
- [ ] All backend endpoints tested
- [ ] Frontend dependencies installed
- [ ] Services created (API, Auth)
- [ ] Models created
- [ ] All screens implemented
- [ ] Permissions configured (Android & iOS)
- [ ] Google Maps API key added
- [ ] Login/logout flow working
- [ ] Track bus feature working
- [ ] Nearby stops feature working
- [ ] Real-time updates working
- [ ] No console errors
- [ ] Build successful (flutter build apk)
- [ ] Tested on actual device

---

## Production Notes

### Security
- Always use HTTPS in production
- Store API keys securely
- Implement rate limiting
- Add CORS headers

### Monitoring
- Add error logging (Sentry/Firebase)
- Monitor WebSocket connections
- Track API response times
- Monitor database queries

### Scaling
- Use CDN for map tiles
- Implement connection pooling
- Cache frequently accessed data
- Consider message queues for real-time updates

---

**Ready to deploy!** 🚀
