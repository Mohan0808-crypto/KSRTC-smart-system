# 📊 Quick Reference & Visual Flows

## System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         TIMETABLE (schedules)                   │
│   Route 1: Bangalore→Mysore | Dep: 05:00 | Arr: 08:00          │
│   Route 2: Bangalore→Mysore | Dep: 08:00 | Arr: 11:00          │
│   Route 3: Bangalore→Mysore | Dep: 11:00 | Arr: 14:00          │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│                    ASSIGNMENT LAYER                             │
│              (trip_assignments - Daily Config)                  │
├─────────────────────────────────────────────────────────────────┤
│ Date: 2026-01-29                                               │
│ ├─ Route 1 → Driver 103 + Bus 20767 → Depot 1                  │
│ ├─ Route 2 → Driver 103 + Bus 20768 → Depot 1                  │
│ └─ Route 3 → Driver 103 + Bus 20769 → Depot 1                  │
└─────────────────────────────────────────────────────────────────┘
                              ↓
┌─────────────────────────────────────────────────────────────────┐
│                    ACTIVE TRACKING LAYER                        │
│              (active_trips - Real-time GPS)                     │
├─────────────────────────────────────────────────────────────────┤
│ Trip #1: STARTED                                                │
│ ├─ Position: 12.9716, 77.5946                                   │
│ ├─ Speed: 45 km/h                                               │
│ └─ Crowd: 65%                                                   │
│                                                                 │
│ Trip #2: SCHEDULED (waiting)                                    │
│ Trip #3: SCHEDULED (waiting)                                    │
└─────────────────────────────────────────────────────────────────┘
         ↙              ↓                ↘
    DRIVER          USERS             DEPOT ADMIN
   Dashboard     Live Tracking        Dashboard
```

---

## User Flows

### 1. Driver Flow

```
DRIVER LOGS IN
    ↓
GET /api/trips/driver/my-trips → [Trip 1, Trip 2, Trip 3]
    ↓
DISPLAY TRIPS WITH STATUS
├─ Trip 1 (05:00): READY TO START [GREEN]
├─ Trip 2 (08:00): UPCOMING [GRAY]
└─ Trip 3 (11:00): UPCOMING [GRAY]
    ↓
DRIVER CLICKS "Start Trip"
    ↓
CHECK: Current time within -10 to +30 min of departure? YES
    ↓
POST /api/trips/start
    ├─ CREATE active_trips record
    ├─ Set status = STARTED
    ├─ Set actual_start_time = NOW
    └─ Mark buses.is_on_trip = 1
    ↓
START GPS POLLING
    ├─ Every 5-10 seconds
    ├─ PUT /api/trips/:id/location
    └─ Send lat, lng, speed
    ↓
DRIVER MOVES CROWD SLIDER
    ↓
PUT /api/trips/:id/update { crowd_level: 65 }
    ├─ Update active_trips.crowd_level
    └─ Sync to buses.crowd_level
    ↓
[REAL-TIME] EMIT WebSocket event
    ├─ Users see "Crowd: 65%" on tracking
    └─ Depot sees "Crowd: 65%" on dashboard
    ↓
DRIVER CLICKS "End Trip"
    ↓
POST /api/trips/:id/end
    ├─ Set status = COMPLETED
    ├─ Set actual_end_time = NOW
    ├─ Mark buses.is_on_trip = 0
    ├─ Clear location (lat, lng = NULL)
    └─ Stop GPS polling
    ↓
TRIP COMPLETED ✅
```

### 2. User Tracking Flow

```
USER OPENS APP
    ↓
CLICKS "Track Live Bus"
    ↓
GET /api/trips/active/all
    ↓
DISPLAY LIST OF ACTIVE BUSES
├─ KA-5000: Bangalore→Mysore (Crowd: 65%)
└─ KA-5001: Bangalore→Mysore (Crowd: 30%)
    ↓
USER CLICKS BUS
    ↓
SHOW MAP
├─ Bus marker at: 12.9716, 77.5946
├─ Route polyline
├─ Crowd level badge
└─ Driver name & contact
    ↓
WEBSOCKET: SUBSCRIBE to trip updates
    ↓
RECEIVE REAL-TIME UPDATES
├─ Location update every 5-10 sec
├─ Crowd update when changed
└─ Speed update when changed
    ↓
UPDATE MAP IN REAL-TIME ✅
```

### 3. Depot Admin Flow

```
DEPOT ADMIN LOGS IN
    ↓
CLICKS "Today's Assignments"
    ↓
GET /api/trip-assignments/depot/:id?date=TODAY
    ↓
DISPLAY ASSIGNMENTS TABLE
├─ Bangalore→Mysore | 05:00 | Driver: Suresh | Bus: KA-5000 | Status: ACTIVE | Crowd: 65%
├─ Bangalore→Mysore | 08:00 | Driver: Suresh | Bus: KA-5001 | Status: SCHEDULED | Crowd: -
└─ Bangalore→Mysore | 11:00 | Driver: Suresh | Bus: KA-5002 | Status: SCHEDULED | Crowd: -
    ↓
CLICK ON ACTIVE TRIP
    ↓
GET /api/trips/:id/track
    ↓
SHOW LIVE MAP
├─ Bus location: 12.9716, 77.5946
├─ Route path
├─ Speed: 45 km/h
├─ Crowd: 65%
└─ Driver: Suresh Babu
    ↓
MONITOR IN REAL-TIME ✅
```

---

## Database Schema Quick View

### trip_assignments
```
┌─────────┬────────────┬───────────┬────────────┬──────────┬──────────┐
│ id      │ schedule_id│ driver_id │ bus_id     │ depot_id │ status   │
├─────────┼────────────┼───────────┼────────────┼──────────┼──────────┤
│ 1       │ 1          │ 103       │ 20767      │ 1        │ ASSIGNED │
│ 2       │ 2          │ 103       │ 20768      │ 1        │ ASSIGNED │
│ 3       │ 3          │ 103       │ 20769      │ 1        │ ASSIGNED │
└─────────┴────────────┴───────────┴────────────┴──────────┴──────────┘

Unique: (schedule_id, assigned_date)
Indexes: driver_date, depot_date, bus_date
```

### active_trips
```
┌─────┬──────────────────┬───────────┬────────────┬──────┬──────┬─────────┐
│ id  │ trip_assignment_id│ schedule_id│ driver_id  │ bus_id│ status│ crowd   │
├─────┼──────────────────┼───────────┼────────────┼──────┼──────┼─────────┤
│ 100 │ 1                │ 1         │ 103        │20767 │STARTED│ 65      │
└─────┴──────────────────┴───────────┴────────────┴──────┴──────┴─────────┘

Plus GPS fields:
  - current_lat, current_lng
  - current_speed_kmph
  - actual_start_time, actual_end_time
```

---

## API Endpoint Quick Reference

### Create/Manage Assignments

**POST /api/trip-assignments**
```json
{
  "schedule_id": 1,
  "assigned_date": "2026-01-29",
  "driver_id": 103,
  "bus_id": 20767,
  "depot_id": 1
}
```
Returns: `{ success: true, assignment_id: 1 }`

---

**GET /api/trip-assignments/depot/1?date=2026-01-29**
```json
Returns: [{
  "id": 1,
  "origin": "Bangalore",
  "destination": "Mysore",
  "departure_time": "05:00",
  "driver_name": "Suresh",
  "bus_number": "KA-5000",
  "trip_status": "ACTIVE",
  "crowd_level": 65
}]
```

---

**DELETE /api/trip-assignments/1**
```
Cancels assignment (only if trip not started)
```

---

### Driver Operations

**GET /api/trips/driver/my-trips?date=2026-01-29**
```json
Returns: [{
  "assignment_id": 1,
  "schedule_id": 1,
  "route": "Bangalore → Mysore",
  "departure": "05:00",
  "arrival": "08:00",
  "bus": "KA-5000",
  "trip_status": "READY",
  "can_start": true
}]
```

---

**POST /api/trips/start**
```json
{
  "trip_assignment_id": 1,
  "schedule_id": 1,
  "driver_id": 103,
  "bus_id": 20767
}
```
Returns: `{ success: true, trip_id: 100 }`

---

**PUT /api/trips/100/update**
```json
{
  "crowd_level": 65,
  "delay_minutes": 2
}
```

---

**PUT /api/trips/100/location**
```json
{
  "lat": 12.9716,
  "lng": 77.5946,
  "speed_kmph": 45
}
```

---

**POST /api/trips/100/end**
```
Completes trip, stops GPS
```

---

### User Tracking

**GET /api/trips/active/all**
```json
Returns: [{
  "id": 100,
  "bus_number": "KA-5000",
  "origin": "Bangalore",
  "destination": "Mysore",
  "current_lat": 12.9716,
  "current_lng": 77.5946,
  "current_speed_kmph": 45,
  "crowd_level": 65,
  "driver_name": "Suresh"
}]
```

---

**GET /api/trips/100/track**
```json
Same as above, for single trip
```

---

## Time-Based Status Logic

### Status Determination

```dart
Duration timeToDeparture = scheduledDeparture.difference(now);

if (dbStatus == 'ACTIVE') {
  return 'ACTIVE';           // Currently running
}

if (dbStatus == 'COMPLETED') {
  return 'COMPLETED';        // Finished
}

if (timeToDeparture.inMinutes <= 10 && timeToDeparture.inMinutes > 0) {
  return 'READY';            // Can click Start
  button.enabled = true;
}

if (timeToDeparture.inMinutes > 10) {
  return 'UPCOMING';         // In future
  button.enabled = false;
}

if (timeToDeparture.inMinutes <= 0 && timeToDeparture.inMinutes > -30) {
  return 'DELAYED';          // Can still start within 30 min
  button.enabled = true;
}
```

### Can Start Rules

```
✅ Can start if:
  - Status is UPCOMING, READY, or DELAYED
  - Current time >= 10 min BEFORE departure
  - Current time <= 30 min AFTER departure
  - No other trip is ACTIVE for this driver/bus

❌ Cannot start if:
  - Status is ACTIVE (already running)
  - Status is COMPLETED
  - Multiple trips at same time
  - Before -10 min of departure
  - After +30 min of departure
```

---

## Security Matrix

### Who Can See What?

```
                     │ Driver │ User │ Depot │ Admin
─────────────────────┼────────┼──────┼───────┼──────
Own Assignments      │   ✅   │  ❌  │   ✅  │  ✅
Other Assignments    │   ❌   │  ❌  │   ❌  │  ✅
Own Active Trip GPS  │   ✅   │  ❌  │   ✅  │  ✅
Other GPS (Public)   │   ❌   │  ✅  │   ✅  │  ✅
Update Crowd         │   ✅   │  ❌  │   ❌  │  ❌
Start/End Trip       │   ✅   │  ❌  │   ❌  │  ❌
Modify Assignment    │   ❌   │  ❌  │   ✅  │  ✅
```

---

## Test Cases

### Test 1: Create Assignment
```
Driver: 103
Bus: 20767
Route: 1 (Bangalore→Mysore)
Date: 2026-01-29

Expected:
- trip_assignments record created
- ID = 1
- Status = ASSIGNED
```

### Test 2: Driver Sees Trip
```
Time: 04:50
Departure: 05:00

Expected:
- GET /api/trips/driver/my-trips returns trip
- trip_status = "READY"
- can_start = true
```

### Test 3: Start Trip
```
POST /api/trips/start with assignment_id=1

Expected:
- active_trips record created with id=100
- status = STARTED
- buses.is_on_trip = 1
- Return trip_id = 100
```

### Test 4: Update GPS
```
PUT /api/trips/100/location
{
  "lat": 12.9716,
  "lng": 77.5946,
  "speed_kmph": 45
}

Expected:
- active_trips.current_lat = 12.9716
- active_trips.current_lng = 77.5946
- buses.current_lat = 12.9716
- buses.current_lng = 77.5946
```

### Test 5: Update Crowd
```
PUT /api/trips/100/update
{
  "crowd_level": 65
}

Expected:
- active_trips.crowd_level = 65
- buses.crowd_level = 65
- WebSocket event emitted
```

### Test 6: End Trip
```
POST /api/trips/100/end

Expected:
- active_trips.status = COMPLETED
- active_trips.actual_end_time = NOW
- buses.is_on_trip = 0
- buses.current_lat = NULL
- buses.current_lng = NULL
```

---

## Dependency Checklist

### Required Packages
```dart
// Flutter
- google_maps_flutter: ^2.0.0
- geolocator: ^9.0.0
- web_socket_channel: ^2.0.0

// Backend
- express: ^4.18.0
- mysql2/promise: ^3.0.0
- jsonwebtoken: ^9.0.0
- socket.io: ^4.5.0
```

### Tables Required
```sql
✅ schedules (existing)
✅ trip_assignments (create)
✅ active_trips (create)
✅ routes (existing)
✅ buses (existing)
✅ users (existing)
✅ depots (existing)
```

---

## Error Handling

### Common Errors

```
400 - Missing required fields
  Solution: Check request body has all fields

400 - Assignment already exists
  Solution: Delete old one or use different date

403 - Not authorized
  Solution: Check driver_id matches token

400 - Trip already started
  Solution: Cannot start same trip twice

500 - Database error
  Solution: Check database connection, logs

404 - Trip not found
  Solution: Verify trip_id exists
```

---

## Performance Tips

### Optimize Queries
- Use indexes: driver_date, depot_date, bus_date
- Pagination: Limit 50 records per page
- Cache: Store driver trips locally in app

### Optimize Frontend
- Use `const` widgets
- Debounce GPS updates (5-10 seconds)
- Use FutureBuilder instead of multiple calls
- Cache images, maps

### Optimize Backend
- Connection pooling: 10-20 connections
- Database connection timeout: 30 seconds
- Query timeout: 5 seconds
- Response caching: 5 minutes for static data

---

**All files ready to deploy!** 🚀
