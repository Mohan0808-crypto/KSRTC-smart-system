# ✅ Implementation Checklist & Next Steps

## Phase 1: Database Setup (⏳ Ready to Deploy)

### Database Migration
- [ ] Run migration: `node backend/migrations/create-trip-tracking-tables.js`
  - Creates `trip_assignments` table
  - Creates `active_trips` table
  - Verifies `schedules` table has `is_active` column

**Expected Output:**
```
✅ trip_assignments table created
✅ active_trips table created
✅ is_active column verified
✅ Trip tracking system ready!
```

---

## Phase 2: Backend API Setup (⏳ Ready to Deploy)

### 1. Register Routes in app.js
**File:** `backend/app.js`

```javascript
// Add this to your existing routes
const tripsRouter = require('./routes/trips');

// ... existing routes ...

// Trip management routes
app.use('/api/trip-assignments', tripsRouter);
app.use('/api/trips', tripsRouter);
```

### 2. Verify Middleware
Ensure your authentication middleware is set up:
```javascript
// auth.js middleware should have:
const auth = (req, res, next) => { /* ... */ };
const roleAuth = (allowedRoles) => { /* ... */ };
```

### 3. Test Backend Endpoints

**Create Assignment:**
```bash
curl -X POST http://localhost:3000/api/trip-assignments \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -d '{
    "schedule_id": 1,
    "assigned_date": "2026-01-29",
    "driver_id": 103,
    "bus_id": 20767,
    "depot_id": 1
  }'
```

**Get Driver's Trips:**
```bash
curl http://localhost:3000/api/trips/driver/my-trips?date=2026-01-29 \
  -H "Authorization: Bearer DRIVER_TOKEN"
```

**Start Trip:**
```bash
curl -X POST http://localhost:3000/api/trips/start \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer DRIVER_TOKEN" \
  -d '{
    "trip_assignment_id": 1,
    "schedule_id": 1,
    "driver_id": 103,
    "bus_id": 20767
  }'
```

---

## Phase 3: Frontend - Driver Dashboard (⏳ Ready to Implement)

### 1. Create Models
- [ ] Copy `DriverTrip` model from `FRONTEND_IMPLEMENTATION_GUIDE.md` to `lib/models/driver_trip.dart`

### 2. Update Driver Dashboard
- [ ] Copy driver dashboard code to `lib/screens/driver/driver_dashboard.dart`
- [ ] Update API endpoints to match your backend URL
- [ ] Test time-based status logic
- [ ] Implement GPS polling

### 3. Test Driver Flow
```
1. Login as driver (driver2)
2. Should see 3 trips (if you have assignments)
3. First trip should show "READY TO START" if within 10 min
4. Click "Start Trip" → Trip status changes to "ACTIVE"
5. Move crowd slider → Should show updates
6. Click "End Trip" → Trip status changes to "COMPLETED"
```

---

## Phase 4: Frontend - User Tracking (⏳ Ready to Implement)

### 1. Create Models
- [ ] Copy `ActiveTrip` model to `lib/models/active_trip.dart`

### 2. Create Track Live Bus Screen
- [ ] Copy tracking screen code to new file: `lib/screens/user/track_live_bus_screen.dart`
- [ ] Integrate Google Maps
- [ ] Implement WebSocket for real-time updates

### 3. Add Navigation
- [ ] Add menu item in user dashboard to open tracking screen
- [ ] Add route in navigation

### 4. Test User Tracking
```
1. Login as regular user
2. Go to "Track Live Bus"
3. Should see list of active buses
4. Click bus → See map with live location
5. Verify crowd level updates in real-time
```

---

## Phase 5: Frontend - Depot Dashboard (⏳ Ready to Implement)

### 1. Create Models
- [ ] Copy `AssignmentWithTrip` model to `lib/models/assignment_with_trip.dart`

### 2. Create Assignments Screen
- [ ] Copy depot assignments code to new file: `lib/screens/depot_admin/depot_assignments.dart`
- [ ] Add navigation in depot admin dashboard

### 3. Test Depot Dashboard
```
1. Login as depot admin
2. Go to "Today's Assignments"
3. Should see all assignments for depot
4. See assigned driver and bus
5. See trip status (ACTIVE/COMPLETED)
6. See crowd level for active trips
```

---

## Phase 6: Real-Time Features (🔧 Optional but Recommended)

### WebSocket Integration
For real-time location and crowd updates:

**Backend WebSocket Handler:**
```javascript
// In your WebSocket setup
io.on('connection', (socket) => {
  // Join trip room
  socket.on('join_trip', (tripId) => {
    socket.join(`trip_${tripId}`);
  });

  // Broadcast location update
  app.emitToClients('location_update', {
    trip_id: tripId,
    lat, lng, speed
  });
});
```

**Frontend WebSocket Listener:**
```dart
void _setupWebSocket() {
  // Listen for location updates
  final channel = WebSocketChannel.connect(
    Uri.parse('ws://localhost:3000/ws'),
  );

  channel.stream.listen((message) {
    final data = jsonDecode(message);
    if (data['type'] == 'location_update') {
      setState(() {
        selectedTrip?.currentLat = data['lat'];
        selectedTrip?.currentLng = data['lng'];
      });
    }
  });
}
```

---

## Phase 7: GPS Integration (🔧 Optional but Recommended)

### Driver GPS Polling
```dart
Timer? _gpsTimer;

void _startGpsPolling() {
  _gpsTimer = Timer.periodic(Duration(seconds: 5), (_) async {
    final position = await Geolocator.getCurrentPosition();
    
    if (activeTrip != null) {
      await ApiService.put(
        '/api/trips/${activeTrip!.tripId}/location',
        {
          'lat': position.latitude,
          'lng': position.longitude,
          'speed_kmph': position.speed * 3.6, // Convert m/s to km/h
        },
        requiresAuth: true,
      );
    }
  });
}

void _stopGpsPolling() {
  _gpsTimer?.cancel();
}
```

---

## Deployment Checklist

### Before Going Live

**Database:**
- [ ] Run migration on production database
- [ ] Verify tables created successfully
- [ ] Check table relationships and indexes

**Backend:**
- [ ] Verify all endpoints are registered
- [ ] Test authentication and role-based access
- [ ] Ensure proper error handling
- [ ] Check database connection pool settings

**Frontend:**
- [ ] Build APK/Windows app
- [ ] Test all user flows end-to-end
- [ ] Verify API endpoints match production URL
- [ ] Test error cases (no trips, network errors, etc.)

**Security:**
- [ ] Verify driver can only see own trips
- [ ] Verify depot sees only own assignments
- [ ] Verify users cannot modify data
- [ ] Ensure all endpoints require authentication

---

## API Endpoint Reference

### Trip Assignment Endpoints
```
POST   /api/trip-assignments              → Create assignment
GET    /api/trip-assignments/depot/:id    → Get depot's assignments
DELETE /api/trip-assignments/:id          → Cancel assignment
```

### Driver Endpoints
```
GET    /api/trips/driver/my-trips         → Get my trips for today
POST   /api/trips/start                   → Start trip
PUT    /api/trips/:id/update              → Update crowd/delay
POST   /api/trips/:id/end                 → End trip
PUT    /api/trips/:id/location            → Update GPS location
```

### User Tracking Endpoints
```
GET    /api/trips/active/all              → Get all active trips
GET    /api/trips/:id/track               → Get specific trip details
```

---

## Troubleshooting Guide

### Issue: "Trip already exists for this date"
**Solution:** Delete existing assignment and try again
```sql
DELETE FROM trip_assignments WHERE schedule_id = 1 AND assigned_date = '2026-01-29';
```

### Issue: Driver cannot start trip
**Check:**
- [ ] Current time is within -10 to +30 minutes of departure
- [ ] Trip status is not already ACTIVE or COMPLETED
- [ ] Driver ID matches the assignment

### Issue: Location not updating
**Check:**
- [ ] GPS is enabled on device
- [ ] Trip is in STARTED status
- [ ] API endpoint is being called
- [ ] WebSocket connection is established

### Issue: Crowd level not showing in timetable
**Check:**
- [ ] Trip is STARTED
- [ ] Crowd level is being updated via API
- [ ] Timetable is listening to WebSocket events

---

## Data Flow Verification

### Happy Path Test (Manual)

**Step 1: Create Assignment**
```
POST /api/trip-assignments
  → Verify record in trip_assignments table
```

**Step 2: Driver Sees Trip**
```
GET /api/trips/driver/my-trips
  → Verify trip appears in list
```

**Step 3: Start Trip**
```
POST /api/trips/start
  → Verify active_trips record created
  → Verify buses.is_on_trip = 1
```

**Step 4: Update GPS**
```
PUT /api/trips/:id/location
  → Verify active_trips.current_lat/lng updated
  → Verify buses.current_lat/lng updated
```

**Step 5: Update Crowd**
```
PUT /api/trips/:id/update
  → Verify crowd_level updated
  → Verify users see update in real-time
```

**Step 6: End Trip**
```
POST /api/trips/:id/end
  → Verify active_trips.status = COMPLETED
  → Verify buses.is_on_trip = 0
  → Verify location cleared
```

---

## Performance Optimization

### Database Indexes
Already created in migration:
- ✅ `idx_driver_date` on (driver_id, assigned_date)
- ✅ `idx_depot_date` on (depot_id, assigned_date)
- ✅ `idx_bus_date` on (bus_id, assigned_date)
- ✅ `idx_status` on status
- ✅ `idx_start_time` on actual_start_time
- ✅ `idx_location` on (current_lat, current_lng)

### Frontend Performance
- Use `const` for immutable widgets
- Cache trip data locally
- Debounce GPS updates (5-10 seconds minimum)
- Use pagination for large trip lists

---

## Next Steps

1. **Run Database Migration**
   ```bash
   cd backend
   node migrations/create-trip-tracking-tables.js
   ```

2. **Register API Routes**
   - Add trips router to app.js

3. **Implement Driver Dashboard**
   - Copy model and screen code
   - Test with existing driver account

4. **Implement User Tracking**
   - Add tracking screen
   - Integrate Google Maps

5. **Implement Depot Dashboard**
   - Add assignments screen
   - Test assignment creation

6. **Add Real-Time Features**
   - Implement WebSocket
   - Add GPS polling

7. **Test End-to-End**
   - Create assignment
   - Driver starts trip
   - User tracks bus
   - Depot sees updates

---

**Questions?** Refer to:
- Architecture: `TIMETABLE_TRACKING_ARCHITECTURE.md`
- Frontend Code: `FRONTEND_IMPLEMENTATION_GUIDE.md`
- Database Schema: Migration file `create-trip-tracking-tables.js`
- API Routes: `backend/routes/trips.js`
