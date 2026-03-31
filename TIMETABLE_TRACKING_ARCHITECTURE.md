# 🚌 Timetable → Real-World Bus Tracking Architecture

## System Overview

Your existing timetable shows **WHERE** buses go and **WHEN**.  
This architecture adds **WHO** (driver), **WHICH** (bus), and **WHERE IS IT NOW** (tracking).

---

## Part 1: Database Schema

### ✅ EXISTING - DO NOT CHANGE
```
schedules (TIMETABLE)
├── id
├── route_id → routes
├── departure_time (HH:MM)
├── arrival_time (HH:MM)
├── days_of_week (Mon,Tue,Wed...)
└── is_active

routes
├── id
├── route_name
├── origin
├── destination
├── distance
└── [other route details]
```

### 🆕 NEW - ADD ASSIGNMENT LAYER

#### 1. **trip_assignments** (Links Timetable Entry → Driver & Bus)
```sql
CREATE TABLE trip_assignments (
  id INT AUTO_INCREMENT PRIMARY KEY,
  schedule_id INT NOT NULL,          -- Links to schedules table
  assigned_date DATE NOT NULL,        -- Which day (2026-01-29)
  driver_id INT NOT NULL,             -- Assigned driver
  bus_id INT NOT NULL,                -- Assigned bus
  depot_id INT NOT NULL,              -- Assigned depot
  status ENUM('ASSIGNED', 'CANCELLED') DEFAULT 'ASSIGNED',
  created_by INT,                     -- Depot admin who created assignment
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  
  UNIQUE KEY unique_assignment (schedule_id, assigned_date),
  FOREIGN KEY (schedule_id) REFERENCES schedules(id),
  FOREIGN KEY (driver_id) REFERENCES users(id),
  FOREIGN KEY (bus_id) REFERENCES buses(id),
  FOREIGN KEY (depot_id) REFERENCES depots(id),
  FOREIGN KEY (created_by) REFERENCES users(id),
  
  INDEX idx_driver_date (driver_id, assigned_date),
  INDEX idx_depot_date (depot_id, assigned_date),
  INDEX idx_bus_date (bus_id, assigned_date),
  INDEX idx_status (status)
);
```

**Data Example:**
```
schedule_id=1, assigned_date=2026-01-29, driver_id=103, bus_id=20767, depot_id=1
```

---

#### 2. **active_trips** (Runtime Trip Instance - GPS Tracking)
```sql
CREATE TABLE active_trips (
  id INT AUTO_INCREMENT PRIMARY KEY,
  trip_assignment_id INT NOT NULL,    -- Link to trip_assignments
  schedule_id INT NOT NULL,           -- Link to schedule (for reference)
  driver_id INT NOT NULL,
  bus_id INT NOT NULL,
  
  status ENUM('SCHEDULED', 'STARTED', 'COMPLETED', 'CANCELLED') DEFAULT 'SCHEDULED',
  
  -- Actual execution times (filled when driver starts/ends)
  actual_start_time DATETIME,
  actual_end_time DATETIME,
  
  -- Real-time tracking
  current_lat DECIMAL(10,8),
  current_lng DECIMAL(11,8),
  current_speed_kmph DECIMAL(5,2),
  last_location_update TIMESTAMP,
  
  -- Updates during trip
  crowd_level INT DEFAULT 0,          -- 0-100 percentage
  delay_minutes INT DEFAULT 0,
  
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  
  FOREIGN KEY (trip_assignment_id) REFERENCES trip_assignments(id),
  FOREIGN KEY (schedule_id) REFERENCES schedules(id),
  FOREIGN KEY (driver_id) REFERENCES users(id),
  FOREIGN KEY (bus_id) REFERENCES buses(id),
  
  INDEX idx_driver (driver_id),
  INDEX idx_bus (bus_id),
  INDEX idx_status (status),
  INDEX idx_start_time (actual_start_time),
  INDEX idx_location (current_lat, current_lng)
);
```

**Data Example:**
```
trip_assignment_id=1, schedule_id=1, driver_id=103, bus_id=20767
status='STARTED', actual_start_time=2026-01-29 05:02:00
current_lat=12.9716, current_lng=77.5946, crowd_level=45
```

---

### 📊 Data Flow Diagram

```
TIMETABLE (schedules table - Template)
│
├─ Route 1: Bangalore→Mysore, Dep: 05:00, Arr: 08:00
├─ Route 2: Bangalore→Mysore, Dep: 08:00, Arr: 11:00
└─ Route 3: Bangalore→Mysore, Dep: 11:00, Arr: 14:00

        ↓ ASSIGN FOR TODAY (trip_assignments)

ASSIGNMENT (2026-01-29)
│
├─ Route 1 → Driver 103 (Suresh) + Bus KA-5000 → Depot 1
├─ Route 2 → Driver 103 (Suresh) + Bus KA-5001 → Depot 1
└─ Route 3 → Driver 103 (Suresh) + Bus KA-5002 → Depot 1

        ↓ DRIVER STARTS TRIP (active_trips)

ACTIVE TRACKING
│
├─ Trip #1 - STARTED, Lat: 12.97, Lng: 77.59, Crowd: 45%
├─ Trip #2 - SCHEDULED (waiting for driver)
└─ Trip #3 - SCHEDULED (waiting for driver)

        ↓ REAL-TIME GPS + CROWD UPDATES

LIVE TRACKING FOR USERS
- See Bus Location on Map
- See Route Path
- See Crowd Level
- See ETA to next stop
```

---

## Part 2: Assignment Logic

### Create Assignment (Depot Admin Action)
```
Depot Admin clicks: "Assign to Driver"
  ↓
SELECT from schedules WHERE date = '2026-01-29' AND is_active = 1
  ↓
Dialog: Pick Driver, Pick Bus, Confirm
  ↓
INSERT INTO trip_assignments (
  schedule_id, assigned_date, driver_id, bus_id, depot_id, status
)
  ↓
Trip Assignment Created ✅
```

### Visibility Rules (Based on Assignments)
```
DRIVER sees assignment IF:
  trip_assignments.driver_id = current_driver_id
  AND trip_assignments.assigned_date = TODAY

DEPOT sees assignment IF:
  trip_assignments.depot_id = current_depot_id
  AND trip_assignments.assigned_date = TODAY

USER sees trip IF:
  active_trips.status = 'STARTED'
  (No security - public tracking)
```

---

## Part 3: Driver Flow

### 1️⃣ Driver Logs In
```
Driver: driver2 (ID: 103)

Backend call:
GET /api/driver/my-trips?date=2026-01-29

Query:
SELECT 
  s.id as schedule_id,
  ta.id as assignment_id,
  ta.status,
  s.departure_time, s.arrival_time,
  r.origin, r.destination, r.distance,
  b.bus_number, b.number_plate,
  d.depot_name
FROM trip_assignments ta
JOIN schedules s ON ta.schedule_id = s.id
JOIN routes r ON s.route_id = r.id
JOIN buses b ON ta.bus_id = b.id
JOIN depots d ON ta.depot_id = d.id
WHERE ta.driver_id = 103 
  AND ta.assigned_date = '2026-01-29'
  AND ta.status != 'CANCELLED'
ORDER BY s.departure_time

Result: 3 trips
┌─────────────────────────────────────┐
│ Bangalore → Mysore (05:00 - 08:00) │
│ Bus: KA-5000 | Depot: Depot 1      │
│ [Start Trip] (Available)           │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Bangalore → Mysore (08:00 - 11:00) │
│ Bus: KA-5001 | Depot: Depot 1      │
│ [Start Trip] (Available)           │
└─────────────────────────────────────┘

┌─────────────────────────────────────┐
│ Bangalore → Mysore (11:00 - 14:00) │
│ Bus: KA-5002 | Depot: Depot 1      │
│ [Start Trip] (Available)           │
└─────────────────────────────────────┘
```

### 2️⃣ Driver Status Based on Time
```
Current Time: 04:50

Trip 1: Bangalore→Mysore (Dep: 05:00)
Status: READY TO START ✅
- Can click "Start Trip"
- Button active

Trip 2: Bangalore→Mysore (Dep: 08:00)
Status: UPCOMING ⏳
- Cannot click "Start Trip"
- Button disabled (message: "Available from 07:50")

Trip 3: Bangalore→Mysore (Dep: 11:00)
Status: UPCOMING ⏳
- Cannot click "Start Trip"
- Button disabled


---

Current Time: 05:05 (Trip 1 started)

Trip 1: Bangalore→Mysore (Dep: 05:00)
Status: ACTIVE 🟢
- Location streaming
- Crowd slider available
- "End Trip" button active

Trip 2: Bangalore→Mysore (Dep: 08:00)
Status: READY TO START ✅
- Button becomes active
- Can click to start

Trip 3: Bangalore→Mysore (Dep: 11:00)
Status: UPCOMING ⏳
```

### 3️⃣ Driver Starts Trip
```
Driver clicks: "Start Trip" for Route 1

Backend:
POST /api/trips/start
{
  trip_assignment_id: 1,
  schedule_id: 1,
  driver_id: 103,
  bus_id: 20767
}

Transaction:
1. INSERT INTO active_trips (
     trip_assignment_id, schedule_id, driver_id, bus_id,
     status='STARTED', actual_start_time=NOW()
   )
   → Returns active_trip_id = 100

2. UPDATE buses SET is_on_trip = 1 WHERE id = 20767

3. START GPS STREAMING
   - Get initial location (12.9716, 77.5946)
   - Update active_trips.current_lat/lng
   - Emit WebSocket event to all users

Response: { success: true, trip_id: 100 }

Frontend:
- Show location map
- Activate crowd slider
- Activate "End Trip" button
- Start GPS polling (every 5-10 seconds)
```

### 4️⃣ Driver Updates Crowd Level
```
Driver moves slider to: 65% (Medium Crowd)

Frontend calls:
PUT /api/trips/100/update
{
  crowd_level: 65,
  delay_minutes: 2  // If delayed
}

Backend:
UPDATE active_trips SET 
  crowd_level = 65,
  delay_minutes = 2,
  updated_at = NOW()
WHERE id = 100

Response: { success: true }

Real-time Events:
- Emit WebSocket: "crowd_updated" → All users/depot
- Update timetable view (show 65% crowd)
- Update bus card for tracking
```

### 5️⃣ Driver Ends Trip
```
Driver clicks: "End Trip"

Backend:
POST /api/trips/100/end
{
  trip_id: 100
}

Transaction:
1. UPDATE active_trips SET 
     status = 'COMPLETED',
     actual_end_time = NOW()
   WHERE id = 100

2. UPDATE buses SET is_on_trip = 0 WHERE id = 20767

3. STOP GPS STREAMING

Response: { success: true, completed_at: "2026-01-29T08:15:00Z" }

Frontend:
- Hide location map
- Disable crowd slider
- Disable "End Trip" button
- Show "Completed" status
```

---

## Part 4: Trip Status Timeline

```
TIME        TRIP 1              TRIP 2              TRIP 3
─────────────────────────────────────────────────────────────
04:50  UPCOMING (Ready)    UPCOMING (Waiting)  UPCOMING (Waiting)
       [Start enabled]     [Start disabled]    [Start disabled]

05:05  ACTIVE             UPCOMING (Ready)    UPCOMING (Waiting)
       [GPS ON]           [Start enabled]     [Start disabled]

08:10  COMPLETED          ACTIVE              UPCOMING (Ready)
       [GPS OFF]          [GPS ON]            [Start enabled]

11:15  COMPLETED          COMPLETED           ACTIVE
       [GPS OFF]          [GPS OFF]           [GPS ON]

14:20  COMPLETED          COMPLETED           COMPLETED
       [GPS OFF]          [GPS OFF]           [GPS OFF]
```

---

## Part 5: GPS Tracking Logic

### Real-time Location Streaming

```
When active_trips.status = 'STARTED':

EVERY 5-10 SECONDS:
  1. Get GPS from device
  2. Calculate speed: distance / time_elapsed
  3. UPDATE active_trips SET
       current_lat = ?,
       current_lng = ?,
       current_speed_kmph = ?,
       last_location_update = NOW()
     WHERE id = 100

  4. EMIT WebSocket event to all listeners:
     {
       type: 'location_update',
       trip_id: 100,
       lat: 12.9716,
       lng: 77.5946,
       speed: 45.2,
       timestamp: '2026-01-29T05:10:00Z'
     }

  5. Frontend subscribers (users, depot):
     - Update marker on map
     - Show breadcrumb trail
     - Show current speed
```

### Location Visibility
```
Location VISIBLE TO:
  ✅ User (if they selected this bus/route)
  ✅ Depot admin (if this is their depot's bus)
  ✅ Admin (all locations)

Location HIDDEN FROM:
  ❌ Other drivers
  ❌ Other depots
  ❌ Users (if trip not STARTED)
```

---

## Part 6: Backend API Endpoints

### Trip Assignment Management
```
POST /api/trip-assignments
  Body: { schedule_id, assigned_date, driver_id, bus_id, depot_id }
  Returns: { assignment_id }
  Auth: Depot Admin

GET /api/trip-assignments?depot_id=1&date=2026-01-29
  Returns: List of all assignments for depot on date
  Auth: Depot Admin

DELETE /api/trip-assignments/:id
  Cancels assignment
  Auth: Depot Admin
```

### Driver Trip Operations
```
GET /api/driver/my-trips?date=2026-01-29
  Returns: All assigned trips for driver today with status
  Auth: Driver

POST /api/trips/start
  Body: { trip_assignment_id, schedule_id, driver_id, bus_id }
  Action: Creates active_trip, enables GPS
  Returns: { trip_id, actual_start_time }
  Auth: Driver

PUT /api/trips/:id/update
  Body: { crowd_level, delay_minutes }
  Action: Updates crowd + delay
  Returns: { success: true }
  Auth: Driver

POST /api/trips/:id/end
  Action: Marks completed, stops GPS
  Returns: { actual_end_time }
  Auth: Driver
```

### User Tracking
```
GET /api/trips/active
  Returns: All STARTED trips with current location
  Auth: User

GET /api/trips/:id/location
  Returns: Current location of trip
  Auth: User

WebSocket: /ws/trips/:id
  Real-time location updates for specific trip
  Auth: User/Depot
```

### Depot Admin Dashboard
```
GET /api/depot/trips?date=2026-01-29
  Returns: All assignments + active trips for depot
  Auth: Depot Admin

GET /api/depot/trips/:id/track
  Returns: Real-time location of specific trip
  Auth: Depot Admin
```

---

## Part 7: Frontend Components

### Driver Dashboard (Updated)
```dart
// SHOW: Only assigned trips for today
_loadMyTrips() {
  GET /api/driver/my-trips?date=TODAY
  
  For each trip:
  - Show status badge (UPCOMING / READY / ACTIVE / COMPLETED)
  - Show [Start Trip] button (enabled only if READY)
  - Show [End Trip] button (visible only if ACTIVE)
  - Show crowd slider (only if ACTIVE)
}

_startTrip(assignmentId) {
  if (current_time < scheduled_departure_time - 10min) {
    Show error: "Trip not ready to start"
    return
  }
  
  POST /api/trips/start { assignment_id }
  → CREATE active_trip record
  → START GPS polling
  → SHOW location map
}

_updateCrowd(tripId, level) {
  PUT /api/trips/:id/update { crowd_level: level }
  → EMIT WebSocket event
}

_endTrip(tripId) {
  POST /api/trips/:id/end
  → UPDATE active_trip status = COMPLETED
  → STOP GPS
}
```

### User Tracking Screen (Updated)
```dart
// SHOW: Active trips only
_loadActiveBuses() {
  GET /api/trips/active
  → Filter by route or bus number
}

_trackTrip(tripId) {
  // Show map with:
  - Current bus location (marker)
  - Route path (polyline)
  - Current crowd level
  - Bus number plate
  - Next stop (if available)
  - Speed (if available)
  
  // Real-time updates
  WebSocket /ws/trips/:id
  → Update marker every 5-10 seconds
}

// Status display
_showTripStatus(trip) {
  if trip.status == 'STARTED':
    "On Route - Crowd: 65% - Speed: 45 km/h"
  else if trip.status == 'COMPLETED':
    "Trip Completed at 08:15"
  else:
    "Not Started"
}
```

### Depot Dashboard (Updated)
```dart
// SHOW: Assignments for my depot today
_loadDepotAssignments() {
  GET /api/depot/trips?date=TODAY
  
  For each assignment:
  - Show route, time, driver, bus
  - Show live location (if STARTED)
  - Show crowd level (if STARTED)
  - Show trip status
}

_trackAssignedTrip(tripId) {
  GET /api/depot/trips/:id/track
  → Show live location on map
  → Show route path
  → Show speed, crowd, delay
}
```

---

## Part 8: WebSocket Events

### Real-time Broadcasting

```javascript
// EVENT: Trip Started
{
  type: 'trip_started',
  trip_id: 100,
  driver_id: 103,
  bus_id: 20767,
  timestamp: '2026-01-29T05:00:00Z'
}
// Sent to: Users, Depot Admin, Admin

---

// EVENT: Location Updated
{
  type: 'location_update',
  trip_id: 100,
  lat: 12.9716,
  lng: 77.5946,
  speed_kmph: 45.2,
  timestamp: '2026-01-29T05:10:00Z'
}
// Sent to: Users watching this trip/route, Depot Admin

---

// EVENT: Crowd Updated
{
  type: 'crowd_update',
  trip_id: 100,
  crowd_level: 65,
  timestamp: '2026-01-29T05:15:00Z'
}
// Sent to: Users watching this trip/route, Depot Admin

---

// EVENT: Trip Completed
{
  type: 'trip_completed',
  trip_id: 100,
  driver_id: 103,
  completed_at: '2026-01-29T08:15:00Z'
}
// Sent to: Users, Depot Admin, Admin
```

---

## Part 9: Security Rules

### Data Filtering Rules

```sql
-- Driver can see ONLY their assignments
SELECT * FROM trip_assignments
WHERE driver_id = ?
  AND assigned_date = CURDATE()

-- Depot can see ONLY their assignments
SELECT * FROM trip_assignments
WHERE depot_id = ?
  AND assigned_date = CURDATE()

-- Users can see ONLY active trips (public)
SELECT * FROM active_trips
WHERE status = 'STARTED'

-- No location data for inactive trips
SELECT * FROM active_trips
WHERE status = 'STARTED'  ← Only started trips have location
  AND current_lat IS NOT NULL
```

### Prevention Rules

```
❌ Driver CANNOT:
  - Start trip before scheduled time - 10 minutes
  - Start trip after scheduled time + 30 minutes
  - Start multiple trips simultaneously
  - See other driver's assignments
  - Edit other trip's crowd level

❌ Depot CANNOT:
  - See other depot's assignments
  - Modify driver's active updates
  - Force start/end a trip

❌ User CANNOT:
  - See location of inactive trips
  - See assignments (only active trips)
  - Modify crowd level
```

---

## Part 10: Implementation Checklist

### Database
- [ ] Create `trip_assignments` table
- [ ] Create `active_trips` table
- [ ] Add indexes for performance
- [ ] Add foreign keys for integrity

### Backend API
- [ ] `POST /api/trip-assignments` - Create assignment
- [ ] `GET /api/trip-assignments?depot_id=X&date=Y` - List assignments
- [ ] `DELETE /api/trip-assignments/:id` - Cancel assignment
- [ ] `GET /api/driver/my-trips?date=TODAY` - Driver sees assigned trips
- [ ] `POST /api/trips/start` - Start trip, create active_trips record
- [ ] `PUT /api/trips/:id/update` - Update crowd/delay
- [ ] `POST /api/trips/:id/end` - End trip
- [ ] `GET /api/trips/active` - Get all active trips for users
- [ ] `GET /api/depot/trips?date=TODAY` - Depot sees assignments
- [ ] WebSocket `/ws/trips/:id` - Real-time location updates

### Driver Frontend
- [ ] Load my trips from `/api/driver/my-trips`
- [ ] Show status: UPCOMING / READY / ACTIVE / COMPLETED
- [ ] Disable start button until within 10 min of departure
- [ ] Call `POST /api/trips/start` on button click
- [ ] Show GPS map when trip ACTIVE
- [ ] Show crowd slider (only when ACTIVE)
- [ ] Call `PUT /api/trips/:id/update` on crowd change
- [ ] Call `POST /api/trips/:id/end` on end button click

### User Frontend
- [ ] Load active trips from `/api/trips/active`
- [ ] Filter by route or bus number
- [ ] Show live location on map
- [ ] Show route path (polyline)
- [ ] Show crowd level
- [ ] Show speed (if available)
- [ ] Real-time WebSocket updates

### Depot Frontend
- [ ] Load depot's assignments from `/api/depot/trips?date=TODAY`
- [ ] Show assignment grid (route, driver, bus, status)
- [ ] Click to see real-time location of active trip
- [ ] Show crowd level during active trip

---

## Part 11: Data Examples

### Example 1: Full Flow

**Time: 04:50 AM, Date: 2026-01-29**

#### Database State:

**schedules (timetable - unchanged)**
```
id  route_id  departure_time  arrival_time  days_of_week  is_active
1   10        05:00:00        08:00:00      Mon,Tue,...   1
2   10        08:00:00        11:00:00      Mon,Tue,...   1
3   10        11:00:00        14:00:00      Mon,Tue,...   1
```

**trip_assignments (created by depot at 04:45)**
```
id  schedule_id  assigned_date  driver_id  bus_id  depot_id  status
1   1            2026-01-29     103        20767   1         ASSIGNED
2   2            2026-01-29     103        20768   1         ASSIGNED
3   3            2026-01-29     103        20769   1         ASSIGNED
```

**active_trips (initially empty)**
```
[empty]
```

#### Driver sees (logged in as 103):
```
GET /api/driver/my-trips?date=2026-01-29

Response:
[
  {
    schedule_id: 1,
    assignment_id: 1,
    route: "Bangalore → Mysore",
    departure: "05:00",
    arrival: "08:00",
    bus: "KA-5000",
    status: "READY",
    can_start: true
  },
  {
    schedule_id: 2,
    assignment_id: 2,
    route: "Bangalore → Mysore",
    departure: "08:00",
    arrival: "11:00",
    bus: "KA-5001",
    status: "UPCOMING",
    can_start: false
  },
  ...
]
```

---

**Time: 05:05 AM - Driver Clicks "Start Trip"**

#### API Call:
```
POST /api/trips/start
{
  trip_assignment_id: 1,
  schedule_id: 1,
  driver_id: 103,
  bus_id: 20767
}
```

#### Database Changes:

**active_trips (NEW RECORD)**
```
id  trip_assignment_id  schedule_id  driver_id  bus_id  status    actual_start_time
100 1                   1            103        20767   STARTED   2026-01-29 05:05:00
```

**buses (UPDATE - Mark as on trip)**
```
id     bus_number  is_on_trip  current_lat  current_lng
20767  KA-5000     1 ← CHANGED  12.9716      77.5946
```

#### GPS Streaming Starts:
```
Every 5 seconds:
- Get device location
- UPDATE active_trips SET current_lat, current_lng, current_speed_kmph
- EMIT WebSocket event "location_update"
```

---

**Time: 05:15 AM - Driver Moves Crowd Slider to 65%**

#### API Call:
```
PUT /api/trips/100/update
{
  crowd_level: 65,
  delay_minutes: 0
}
```

#### Database Changes:

**active_trips (UPDATE)**
```
id  crowd_level  delay_minutes  updated_at
100 65 ← CHANGED  0             2026-01-29 05:15:00
```

#### WebSocket Event Broadcast:
```
{
  type: 'crowd_update',
  trip_id: 100,
  crowd_level: 65,
  timestamp: '2026-01-29T05:15:00Z'
}
```

#### What Users See:
- Timetable updates to show "Crowd: 65%"
- Bus tracking card shows "Medium Crowd"
- Depot dashboard shows crowd update

---

**Time: 08:20 AM - Driver Clicks "End Trip"**

#### API Call:
```
POST /api/trips/100/end
{
  trip_id: 100
}
```

#### Database Changes:

**active_trips (UPDATE)**
```
id  status        actual_end_time
100 COMPLETED ←   2026-01-29 08:20:00
    GPS OFF ←
```

**buses (UPDATE)**
```
id     is_on_trip  current_lat  current_lng
20767  0 ← CHANGED  NULL ← CLEAR  NULL ← CLEAR
```

#### GPS Streaming Stops
- No more location updates
- Trip removed from active tracking
- Status shows "Trip Completed at 08:20"

---

## Part 12: Frontend State Management

### Driver Dashboard State
```dart
class DriverTrip {
  int scheduleId;
  int assignmentId;
  String route;
  String departure;
  String arrival;
  String bus;
  String status;  // UPCOMING, READY, ACTIVE, COMPLETED
  bool canStart;  // Based on time logic
}

enum TripStatus {
  upcoming,      // In future
  ready,         // Within 10 min of start
  active,        // Started by driver
  completed      // Ended by driver
}

class DriverDashboardState {
  List<DriverTrip> todayTrips = [];
  DriverTrip? activeTrip;          // Currently running
  LatLng? currentLocation;
  int? currentSpeed;
  int crowdLevel = 0;              // 0-100
}
```

### User Tracking State
```dart
class TrackingTrip {
  int tripId;
  String route;
  String busNumber;
  String driver;
  LatLng currentLocation;
  List<LatLng> routePath;
  double currentSpeed;
  int crowdLevel;
  String status;  // "On Route", "Not Started", "Completed"
  DateTime startTime;
}

class UserTrackingState {
  List<TrackingTrip> activeBuses = [];
  TrackingTrip? selectedTrip;
  GoogleMapController? mapController;
}
```

---

## Part 13: Time-Based Status Logic

### Driver App Status Determination
```dart
String getTripStatus(
  DateTime scheduledDeparture,
  TripStatus dbStatus
) {
  DateTime now = DateTime.now();
  Duration timeToDeparture = scheduledDeparture.difference(now);
  
  if (dbStatus == 'COMPLETED') return 'COMPLETED';
  if (dbStatus == 'ACTIVE') return 'ACTIVE';
  
  // UPCOMING vs READY decision
  if (timeToDeparture.inMinutes <= 10 && timeToDeparture.inMinutes > 0) {
    return 'READY';     // Can click Start
  } else if (timeToDeparture.inMinutes > 10) {
    return 'UPCOMING';  // Cannot start yet
  } else if (timeToDeparture.inMinutes <= 0) {
    return 'DELAYED';   // Missed departure time, but can still start within 30 min
  }
}

bool canStartTrip(
  DateTime scheduledDeparture,
  TripStatus currentStatus
) {
  if (currentStatus == 'ACTIVE') return false;  // Already running
  if (currentStatus == 'COMPLETED') return false;
  
  DateTime now = DateTime.now();
  Duration timeToDeparture = scheduledDeparture.difference(now);
  Duration timeAfterDeparture = now.difference(scheduledDeparture);
  
  // Can start from 10 min before to 30 min after scheduled time
  return (timeToDeparture.inMinutes <= 10 && timeToDeparture.inMinutes >= -10) ||
         (timeAfterDeparture.inMinutes <= 30);
}
```

---

## Summary: What's NOT Changing

✅ **KEEP AS-IS:**
- Timetable UI (shows routes, times, bus types)
- Route creation and management
- Bus/Depot/Driver master data
- User journey planner
- Pass purchase system

---

## Summary: What's NEW

🆕 **ADD:**
- `trip_assignments` table - Assign driver/bus/depot to each timetable entry
- `active_trips` table - Runtime tracking of actual trips
- Driver assignment layer - Only see assigned trips
- GPS streaming - Real-time location during trip
- Crowd updates - Driver can update during trip
- WebSocket events - Real-time updates to all users
- Backend API endpoints - For all trip operations
- Frontend logic - Status determination, time checks, permission rules

