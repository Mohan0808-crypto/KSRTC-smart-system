# Driver Dashboard Complete Architecture

## 🏗️ System Flow Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                      DRIVER APP (Flutter Web)                   │
│               https://ksrtc-7d553.web.app                       │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
        ┌──────────────────────────────────────────┐
        │  Driver Dashboard (driver_dashboard.dart)│
        │  ├─ Display Today's Schedule             │
        │  ├─ Show Distance & Travel Time          │
        │  ├─ AUTO-START checks (every min)        │
        │  └─ Active Trip controls                 │
        └──────────────────────────────────────────┘
                              │
                    ┌─────────┴──────────┐
                    ▼                    ▼
        ┌──────────────────────┐  ┌──────────────────────┐
        │  START TRIP Button   │  │  AUTO-START Timer    │
        │  (Manual)            │  │  (Automatic)         │
        └──────────────────────┘  └──────────────────────┘
                    │                    │
                    └─────────┬──────────┘
                              ▼
        ┌──────────────────────────────────────────┐
        │  POST /schedules/:id/start               │
        │  Payload: {latitude, longitude, bus_id,  │
        │            assignment_id, assigned_date} │
        └──────────────────────────────────────────┘
                              │
                              ▼
        ┌──────────────────────────────────────────┐
        │  Backend API (Node.js/Express)           │
        │  routes/schedules.js /:id/start          │
        │  ├─ Validate assignment exists           │
        │  ├─ Update status to IN_PROGRESS         │
        │  ├─ Update bus location (lat, lng)       │
        │  └─ Create active_trips entry            │
        └──────────────────────────────────────────┘
                              │
                    ┌─────────┴──────────┐
                    ▼                    ▼
        ┌──────────────────────┐  ┌──────────────────────┐
        │ driver_assignments   │  │  active_trips        │
        │ Table Updates        │  │  Table Created       │
        │                      │  │                      │
        │ status = IN_PROGRESS │  │ status = STARTED     │
        │ started_at = NOW()   │  │ actual_start_time    │
        └──────────────────────┘  └──────────────────────┘
                    │                    │
                    └─────────┬──────────┘
                              ▼
        ┌──────────────────────────────────────────┐
        │  Frontend Updates (setState)             │
        │  ├─ _isTripActive = true                 │
        │  ├─ Show Active Trip Card                │
        │  ├─ Start Location Streaming (5 sec)     │
        │  └─ WebSocket: driver join bus           │
        └──────────────────────────────────────────┘
                              │
                              ▼
        ┌──────────────────────────────────────────┐
        │  Trip Running State                      │
        │  ├─ GPS Location: Every 5 seconds        │
        │  ├─ Crowd Level: Driver can update       │
        │  ├─ Delay Status: Driver can toggle      │
        │  ├─ Trip Duration: Live counter          │
        │  └─ End Trip: When destination reached   │
        └──────────────────────────────────────────┘
```

---

## 📊 Data Flow: Trip Starting

### Client-Side (Flutter Web)

```dart
// Step 1: Display Trip Card
_buildTripCard(trip)
├─ Extract: schedule_id, departure_time, arrival_time
├─ Calculate: _calculateTravelTime() → "4:30"
├─ Display: Distance (from trip['distance'])
└─ Show: START TRIP button (if _isWithinStartWindow)

// Step 2: User Taps START TRIP
_startTrip(assignment)
├─ Check: _isWithinStartWindow(trip)
│  └─ If False: Show error, return
├─ Request: Location permission
├─ Get: Current GPS location
└─ Call: ApiService.post('/schedules/{schedule_id}/start')
   └─ Payload: {latitude, longitude, bus_id, ...}

// Step 3: Handle Response
if (response['success']) {
  setState(() {
    _isTripActive = true;
    _currentAssignment = assignment;
  });
  _startLocationStreaming();  // Send GPS every 5 sec
}
```

### Server-Side (Node.js)

```javascript
// Step 1: Receive START TRIP Request
POST /schedules/:id/start
├─ Extract: schedule_id, driver_id (from JWT), latitude, longitude
│
// Step 2: Find Assignment
db.query(
  SELECT da.* FROM driver_assignments da
  JOIN schedules s ON da.schedule_id = s.id
  WHERE da.schedule_id = ? AND da.driver_id = ? 
  AND DATE(da.assigned_date) = ?
)
├─ Query returns: assignment details (id, bus_id, etc.)
│
// Step 3: Update Status
UPDATE driver_assignments 
SET status = 'IN_PROGRESS', started_at = NOW()
WHERE id = assignment.id

// Step 4: Create/Update Tracking
INSERT INTO active_trips (schedule_id, driver_id, bus_id, ...)
VALUES (?, ?, ?, ...)
├─ Updates user tracking in real-time
│
// Step 5: Send Response
{
  success: true,
  message: 'Trip started successfully',
  assignment_id: 1234
}
```

### Database Changes

```sql
-- BEFORE Trip Start
SELECT * FROM driver_assignments 
WHERE id = 1234;
-- status: ASSIGNED
-- started_at: NULL
-- Status Code: Ready to start

-- AFTER Trip Start
SELECT * FROM driver_assignments 
WHERE id = 1234;
-- status: IN_PROGRESS
-- started_at: 2026-02-05 14:35:22
-- Status Code: Running

-- New Entry Created
SELECT * FROM active_trips WHERE assignment_id = 1234;
-- status: STARTED
-- actual_start_time: 2026-02-05 14:35:22
-- current_lat: 12.9352
-- current_lng: 77.6245
-- Used for real-time user tracking
```

---

## 🔄 AUTO-START Trip Flow

```
Timer Every Minute (60,000ms)
        │
        ▼
_checkAndAutoStartTrips()
        │
        ├─ Get Current Time
        │
        └─ For each ASSIGNED trip:
           │
           ├─ Extract departure_time (e.g., "10:30")
           │
           ├─ Calculate time diff:
           │  timeDiff = (trip_hour*60 + trip_min) 
           │           - (now_hour*60 + now_min)
           │
           ├─ If -1 <= timeDiff <= 2 (within 2 min of departure)
           │  │
           │  ├─ Check: !_isTripActive
           │  │
           │  └─ Call: _autoStartTrip(trip)
           │     └─ Internally calls: _startTrip(trip)
           │
           └─ Print: "⏰ Auto-starting trip..."
```

**Example Timeline:**
```
09:58 - Check: Departure 10:00
        timeDiff = 10:00 - 09:58 = 2 min ✓ (will auto-start)
        
09:59 - Check: Departure 10:00
        timeDiff = 10:00 - 09:59 = 1 min ✓ (will auto-start)
        
10:00 - Check: Departure 10:00
        timeDiff = 10:00 - 10:00 = 0 min ✓ (will auto-start)
        [TRIP STARTS]
        
10:01 - Check: Trip is IN_PROGRESS
        Skip (already started)
```

---

## 📍 Location Streaming

```
Once Trip Started:
        │
        ├─ _startLocationStreaming() called
        │
        ├─ Timer Every 5 Seconds:
        │  │
        │  ├─ Get current GPS: locationProvider.getCurrentLocation()
        │  │
        │  ├─ Send to WebSocket:
        │  │  {
        │  │    "type": "location_update",
        │  │    "driver_id": 102,
        │  │    "bus_id": 15,
        │  │    "latitude": 12.9352,
        │  │    "longitude": 77.6245,
        │  │    "timestamp": 1707136200000
        │  │  }
        │  │
        │  └─ Also UPDATE buses table:
        │     UPDATE buses 
        │     SET current_lat = 12.9352, current_lng = 77.6245
        │
        └─ Continue until trip ends
```

**Real-Time User Tracking:**
```
User App                          Server                Driver App
    │                              │                         │
    ├─ Open Track Bus ─────────────>                         │
    │                     GET /active-trips                  │
    │  <───────────────────────────────┤                     │
    │  Returns: {current_lat, current_lng}                   │
    │                                                         │
    │                              <───────────── Location every 5s
    │                              UPDATE buses              │
    │                              current_lat = X           │
    │                              current_lng = Y           │
    │                                                         │
    ├─ Poll GET /active-trips ─────> Return updated location
    │  <─────────────────────────────┤                       │
    │  Update map marker position                            │
    │  Calculate: distance, ETA                              │
    │                                                         │
    └─ Real-time tracking! (Every 5-10 sec)
```

---

## 🎯 Distance Calculation

```dart
_calculateTravelTime(trip) {
  // Input: departure_time = "10:00", arrival_time = "14:30"
  
  // Step 1: Parse times
  final depParts = "10:00".split(':');    // ["10", "00"]
  final arrParts = "14:30".split(':');    // ["14", "30"]
  
  // Step 2: Convert to minutes
  final depMinutes = 10*60 + 0 = 600;     // 10:00 = 600 min
  final arrMinutes = 14*60 + 30 = 870;    // 14:30 = 870 min
  
  // Step 3: Calculate difference
  var diff = 870 - 600 = 270 minutes;     // 270 minutes
  
  // Step 4: Handle next-day trips
  if (diff < 0) diff += 1440;             // Add 24 hours if negative
  
  // Step 5: Convert to hours:minutes
  final hours = 270 ~/ 60 = 4;            // 4 hours
  final minutes = 270 % 60 = 30;          // 30 minutes
  
  // Output: "4:30"
  return '$hours:${minutes.toString().padLeft(2, '0')}';
}
```

**Examples:**
- 10:00 → 14:30 = 4:30 ✓
- 22:00 → 02:00 (next day) = 4:00 ✓ (handled by +1440 check)
- 18:30 → 20:15 = 1:45 ✓

---

## 🛢️ Database Schema (Relevant Tables)

### driver_assignments
```sql
CREATE TABLE driver_assignments (
  id INT PRIMARY KEY AUTO_INCREMENT,
  driver_id INT,                         -- Foreign key: users.id
  schedule_id INT,                       -- Foreign key: schedules.id
  bus_id INT,                            -- Foreign key: buses.id
  depot_id INT,
  assigned_date DATE,                    -- e.g., 2026-02-05
  status ENUM('ASSIGNED','IN_PROGRESS','COMPLETED'),
  crowd_level INT DEFAULT 0,             -- 0-100%
  delay_minutes INT DEFAULT 0,
  started_at DATETIME,                   -- When trip started
  completed_at DATETIME,                 -- When trip ended
  actual_departure_time DATETIME,
  actual_arrival_time DATETIME,
  created_at TIMESTAMP DEFAULT NOW()
);

-- Key Queries:
-- Get today's assignments for driver:
SELECT * FROM driver_assignments
WHERE driver_id = 102 AND DATE(assigned_date) = CURDATE()
ORDER BY schedule_id;

-- Find active trip:
SELECT * FROM driver_assignments
WHERE driver_id = 102 AND status = 'IN_PROGRESS'
LIMIT 1;
```

### active_trips (for user tracking)
```sql
CREATE TABLE active_trips (
  id INT PRIMARY KEY AUTO_INCREMENT,
  schedule_id INT,
  driver_id INT,
  bus_id INT,
  status ENUM('STARTED','COMPLETED'),
  actual_start_time DATETIME,
  actual_end_time DATETIME,
  current_lat DECIMAL(10, 8),            -- Current position
  current_lng DECIMAL(11, 8),            -- Current position
  last_location_update DATETIME,         -- When location last updated
  crowd_level INT,
  delay_minutes INT
);

-- Key Queries:
-- Get all active buses (for user app):
SELECT * FROM active_trips
WHERE status = 'STARTED'
AND assigned_date = CURDATE()
ORDER BY actual_start_time;
```

### schedules
```sql
CREATE TABLE schedules (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_id INT,
  bus_id INT,
  departure_time TIME,                   -- e.g., 10:00:00
  arrival_time TIME,                     -- e.g., 14:30:00
  days_of_week VARCHAR(50),              -- "Mon-Sun"
  is_active BOOLEAN DEFAULT 1,
  driver_id INT,
  depot_id INT
);
```

### routes
```sql
CREATE TABLE routes (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_name VARCHAR(100),               -- e.g., "Bangalore-Mysore"
  origin VARCHAR(100),                   -- e.g., "Bangalore"
  destination VARCHAR(100),              -- e.g., "Mysore"
  distance DECIMAL(8, 2),                -- e.g., 120.50 km
  total_stops INT,
  is_active BOOLEAN DEFAULT 1
);
```

---

## 🔑 Key Improvements Made

| Issue | Before | After | Benefit |
|-------|--------|-------|---------|
| Start Trip | Would fail silently | Detailed error messages | Drivers know what's wrong |
| Assignment Data | Null crashes | Null-safe handling | Robust error recovery |
| Time Display | Hidden | Shows duration | Drivers know trip length |
| Distance Display | Hidden | Shows km | Drivers know route length |
| Time Window | Too restrictive (-180min) | Flexible (-60min) | Drivers can start flexibly |
| Logging | Minimal | Detailed logs | Easy debugging |
| Auto-Start | Not working | Every minute check | Convenient auto-start |
| Location | Optional | Required for trip | Real-time tracking guaranteed |

---

## ✨ Production Checklist

- [x] Start Trip button working
- [x] Distance displaying
- [x] Travel time displaying
- [x] Location tracking
- [x] Auto-start functioning
- [x] Error messages helpful
- [x] Database assignments created
- [x] 30-day rolling window maintained
- [ ] Cloud database configured
- [ ] Backend deployed to cloud
- [ ] Frontend API URL updated to cloud backend

---

*Last Updated: February 5, 2026*
*Version: 1.0*
