# 🗺️ Real-World Bus Tracking - Quick Reference

Fast reference for all API endpoints, code snippets, and implementation details.

---

## API Endpoints

### Authentication
```
POST   /api/auth/login        → Login with username/password/role
POST   /api/auth/logout       → Logout (requires auth)
GET    /api/auth/me           → Get current user profile
```

### Bus Tracking
```
GET    /api/buses/track?number_plate=KA-5000         → Get bus by plate
GET    /api/buses/active?city=Bangalore                → All active buses in city
GET    /api/nearby/stops?lat=12.97&lng=77.59&radius=5  → Nearby bus stops
GET    /api/nearby/depots?lat=12.97&lng=77.59&radius=5 → Nearby depots
GET    /api/routes/:routeId/details                   → Route with stops
```

### Real-Time
```
WS     /api/ws/track/:tripId   → WebSocket for live updates
```

---

## Database Schema

### buses (new columns)
```sql
current_lat      DECIMAL(10, 8)   -- Latitude
current_lng      DECIMAL(11, 8)   -- Longitude
speedKmph        DECIMAL(5, 2)    -- Current speed
is_on_trip       TINYINT(1)       -- Is bus active?
```

### bus_stops
```sql
id               INT PK
stop_name        VARCHAR(100)
latitude         DECIMAL(10, 8)
longitude        DECIMAL(11, 8)
address          TEXT
city             VARCHAR(50)
is_active        TINYINT(1)
```

### route_stops
```sql
id                         INT PK
route_id                   INT FK
stop_name                  VARCHAR(100)
stop_order                 INT
latitude                   DECIMAL(10, 8)
longitude                  DECIMAL(11, 8)
estimated_minutes_from_origin INT
```

### active_trips
```sql
id                   INT PK
schedule_id          INT FK
driver_id            INT FK
bus_id               INT FK
status               ENUM('STARTED', 'COMPLETED')
current_lat          DECIMAL(10, 8)
current_lng          DECIMAL(11, 8)
current_speed_kmph   DECIMAL(5, 2)
crowd_level          INT (0-100)
delay_minutes        INT
actual_start_time    TIMESTAMP
actual_end_time      TIMESTAMP
```

---

## Feature Flows

### User Track Bus Flow
```
┌─────────────────────────────────┐
│ 1. User enters bus plate: KA-5000 │
└──────────────┬──────────────────┘
               ↓
┌────────────────────────────────────────────┐
│ 2. API: GET /api/buses/track?number_plate  │
└──────────────┬─────────────────────────────┘
               ↓
       ┌───────────────┐
       │ Bus Active?   │
       └───┬─────────┬─┘
           │         │
          YES       NO
           │         │
    ┌──────┴─┐      │
    │ Show   │      └─→ "Bus not started yet"
    │ Map    │
    └──────┬─┘
           ↓
    ┌──────────────────┐
    │ Show on Map:     │
    │ • Bus marker     │
    │ • Route polyline │
    │ • Origin/Dest    │
    │ • Bus info panel │
    └──────────────────┘
```

### Nearby Search Flow
```
┌──────────────────────────┐
│ 1. User grants location  │
└──────────────┬───────────┘
               ↓
┌──────────────────────────────────────────┐
│ 2. Get device GPS (lat, lng)             │
└──────────────┬───────────────────────────┘
               ↓
┌──────────────────────────────────────────┐
│ 3. API: /api/nearby/stops?lat=X&lng=Y&   │
│          radius=5km                      │
└──────────────┬───────────────────────────┘
               ↓
┌──────────────────────────────────────────┐
│ 4. Show map with:                        │
│ • User location (blue)                   │
│ • Nearby stops (green, sorted by distance)│
│ • Nearby depots (red, sorted by distance)│
└──────────────────────────────────────────┘
               ↓
       ┌────────────────┐
       │ User pans map? │
       └────┬────────┬──┘
           YES      NO
            │        │
     ┌──────┴─┐      │
     │ Re-fetch        │
     │ nearby data    │
     └──────┬─┘       │
            └────┬────┘
                 ↓
          [Display continues]
```

### Login/Logout Flow
```
┌────────────────────┐
│ 1. Show login screen │
│    with role selector │
└─────────┬──────────┘
          ↓
┌────────────────────────────────┐
│ 2. User selects role:          │
│    User / Driver / Depot / Admin│
└─────────┬──────────────────────┘
          ↓
┌────────────────────────────────┐
│ 3. Enter username & password   │
└─────────┬──────────────────────┘
          ↓
┌──────────────────────────────────┐
│ 4. POST /api/auth/login          │
│    {username, password, role}    │
└──────────┬───────────────────────┘
           ↓
    ┌──────────────┐
    │ Valid?       │
    └──┬──────────┬┘
      YES        NO
       │          │
       │          └─→ Show error
       ↓
┌──────────────────────┐
│ 5. Save token secure │
│    (FlutterSecure)   │
└──────────┬───────────┘
           ↓
┌──────────────────────┐
│ 6. Navigate to home  │
└──────────────────────┘
           
           ...

┌──────────────────────┐
│ 7. User taps logout  │
└──────────┬───────────┘
           ↓
┌──────────────────────┐
│ 8. Show confirmation │
└──────────┬───────────┘
           ↓
┌──────────────────────┐
│ 9. POST /api/auth/   │
│    logout            │
└──────────┬───────────┘
           ↓
┌──────────────────────┐
│ 10. Delete token     │
│     Clear prefs      │
└──────────┬───────────┘
           ↓
┌──────────────────────┐
│ 11. Redirect to login│
└──────────────────────┘
```

---

## Code Snippets

### Initialize Services
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AuthService.init(); // Initialize auth
  runApp(const MyApp());
}
```

### Login
```dart
final result = await AuthService.login(
  username: 'user1',
  password: 'password123',
  role: 'user',
);

if (result['success']) {
  Navigator.pushReplacementNamed(context, '/home');
} else {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(result['error'])),
  );
}
```

### Track Bus
```dart
final result = await ApiService.get(
  '/buses/track?number_plate=KA-5000',
  requiresAuth: true,
);

if (result['success']) {
  final bus = BusTrackingData.fromJson(result['trip']);
  
  // Update map with bus data
  setState(() {
    trackingData = bus;
  });
}
```

### Nearby Search
```dart
final result = await ApiService.get(
  '/nearby/stops?lat=${userLat}&lng=${userLng}&radius=5',
  requiresAuth: true,
);

final stops = (result['data'] as List)
    .map((s) => NearbyStop.fromJson(s))
    .toList();
```

### Logout
```dart
final success = await AuthService.logout();

if (success) {
  Navigator.of(context).pushNamedAndRemoveUntil(
    '/login',
    (route) => false,
  );
}
```

### WebSocket Setup
```dart
_wsChannel = WebSocketChannel.connect(
  Uri.parse('ws://localhost:3000/api/ws/track/123'),
);

_wsChannel.stream.listen(
  (message) {
    final data = jsonDecode(message);
    setState(() {
      // Update UI with real-time data
    });
  },
  onError: (error) => print('WebSocket error: $error'),
  onDone: () => print('WebSocket closed'),
);
```

---

## Map Implementation

### Google Maps Setup
```dart
GoogleMap(
  onMapCreated: (controller) {
    mapController = controller;
  },
  initialCameraPosition: CameraPosition(
    target: LatLng(12.9716, 77.5946),
    zoom: 15,
  ),
  markers: markers,      // Bus, stops, depots
  polylines: polylines,  // Route path
)
```

### Add Bus Marker
```dart
markers.add(
  Marker(
    markerId: MarkerId('bus_location'),
    position: LatLng(bus.currentLat, bus.currentLng),
    infoWindow: InfoWindow(
      title: bus.busNumber,
      snippet: 'Speed: ${bus.currentSpeed} km/h',
    ),
  ),
);
```

### Draw Route Polyline
```dart
polylines.add(
  Polyline(
    polylineId: PolylineId('route'),
    points: bus.routeStops
        .map((s) => LatLng(s.lat, s.lng))
        .toList(),
    color: Colors.blue,
    width: 5,
  ),
);
```

### Center Map on Bus
```dart
mapController.animateCamera(
  CameraUpdate.newLatLng(
    LatLng(bus.currentLat, bus.currentLng),
  ),
);
```

---

## Security Rules

### Visibility Matrix
```
┌──────────┬────────┬────────┬──────────┬────────┐
│ Data     │ User   │ Driver │ Depot    │ Admin  │
├──────────┼────────┼────────┼──────────┼────────┤
│ Own Data │   ✅   │   ✅   │    ✅    │   ✅   │
│ Other    │   ❌   │   ❌   │    ❌    │   ✅   │
│ Active   │   ✅   │   ✅   │    ✅    │   ✅   │
│ Trips    │  ONLY  │  ONLY  │   ONLY   │  ALL   │
│ GPS      │  WHEN  │  WHEN  │   WHEN   │  WHEN  │
│          │ STARTED│ASSIGNED│ ASSIGNED │ ACTIVE │
└──────────┴────────┴────────┴──────────┴────────┘
```

### Permission Checks
```dart
// Check user role before showing data
final role = await AuthService.getCurrentRole();

if (role == 'user') {
  // Show only active public buses
} else if (role == 'driver') {
  // Show only own trips
} else if (role == 'depot') {
  // Show only depot buses
} else if (role == 'admin') {
  // Show everything
}
```

---

## Error Handling

### Common Errors
```
401 Unauthorized
  → Token expired
  → Solution: Call /auth/login again

403 Forbidden
  → User doesn't have permission
  → Solution: Check role and data ownership

404 Not Found
  → Bus/stop/route not found
  → Solution: Verify bus plate or stop ID

Network Error
  → API unreachable
  → Solution: Check server running, WiFi

WebSocket Connection Failed
  → Cannot connect to real-time updates
  → Solution: Verify WebSocket server, firewall
```

---

## Testing Checklist

- [ ] Login with all 4 roles
- [ ] Logout works correctly
- [ ] Track bus with valid plate
- [ ] Bus not found shows message
- [ ] Map displays correctly
- [ ] Markers show correct positions
- [ ] Route polyline draws
- [ ] Real-time updates working
- [ ] Nearby stops search works
- [ ] Nearby depots search works
- [ ] Map panning/zooming works
- [ ] Location permission flow
- [ ] Back button behavior correct
- [ ] No API errors in console
- [ ] Performance acceptable

---

## Deployment

### Run Migration
```bash
node backend/migrations/add-tracking-columns.js
```

### Build & Run Backend
```bash
cd backend
npm start  # Runs on port 3000
```

### Build Flutter App
```bash
cd frontend
flutter build apk              # Android
flutter build ios              # iOS
flutter build windows          # Windows
flutter build macos           # macOS
```

---

## Files Structure

```
d:\SRP\
├── backend/
│   ├── routes/
│   │   ├── tracking.js          ← Tracking endpoints
│   │   ├── auth.js              ← Auth endpoints
│   │   └── ...
│   ├── migrations/
│   │   ├── add-tracking-columns.js
│   │   └── ...
│   └── app.js
│
├── lib/
│   ├── services/
│   │   ├── api_service.dart
│   │   └── auth_service.dart
│   ├── models/
│   │   └── bus_tracking_model.dart
│   ├── screens/
│   │   ├── auth/
│   │   │   └── login_screen.dart
│   │   ├── user/
│   │   │   ├── track_bus_screen.dart
│   │   │   └── nearby_stops_screen.dart
│   │   └── common/
│   │       ├── home_screen.dart
│   │       └── profile_screen.dart
│   └── main.dart
│
├── REALWORLD_BUS_TRACKING_IMPLEMENTATION.md
├── USER_TRACKING_IMPLEMENTATION_GUIDE.md
└── REALWORLD_BUS_TRACKING_SETUP_GUIDE.md
```

---

## Quick Commands

```bash
# Backend setup
cd backend && npm install
node migrations/add-tracking-columns.js
npm start

# Frontend setup
flutter pub get
flutter run

# Test endpoints
curl http://localhost:3000/api/buses/track?number_plate=KA-5000 -H "Authorization: Bearer TOKEN"

# Build release
flutter build apk --release
flutter build ios --release
```

---

**Ready to implement!** 🚀
