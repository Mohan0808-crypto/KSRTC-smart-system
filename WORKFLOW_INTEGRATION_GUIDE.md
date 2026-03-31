# Smart Transportation System - Complete Workflow Integration

## System Architecture

```
Database Layer (Schedules + Assignments)
    ↓
Backend APIs (Route-aware, Location-filtered)
    ↓
Frontend Views (Role-based, Real-time updates)
    ↓
Users (Depot Admin, Driver, User, Super Admin)
```

## 1. DEPOT ADMIN WORKFLOW (Example: Bangalore Depot)

### A. Depot Dashboard - Location-Specific View

**Endpoint**: `GET /api/depot/today-schedule?depot_id=1&assigned_date=2026-01-17`

**Returns**:
```json
{
  "depot": {
    "id": 1,
    "name": "Bangalore Central Depot",
    "location": "Bangalore"
  },
  "schedules": [
    {
      "schedule_id": 101,
      "route_id": "R001",
      "origin": "Bangalore",
      "destination": "Mysore",
      "departure_time": "05:00:00",
      "arrival_time": "08:00:00",
      "bus_number": "KA-5000",
      "bus_type": "NORMAL",
      "capacity": 50,
      "current_driver": "Rajesh Kumar",
      "current_driver_id": 10,
      "assignment_id": 501,
      "assignment_status": "ASSIGNED",
      "stops": [7 stops with timings]
    }
  ],
  "drivers_available": [
    {
      "driver_id": 10,
      "name": "Rajesh Kumar",
      "phone": "9876543210",
      "current_trips_today": 6,
      "next_available_time": "14:00"
    }
  ],
  "buses_available": [
    {
      "bus_id": 25,
      "bus_number": "KA-5000",
      "route_id": "R001",
      "capacity": 50,
      "status": "AVAILABLE"
    }
  ]
}
```

### B. Depot Admin Actions

#### 1. View Routes for Their Location
```
GET /api/depot/available-routes?depot_id=1
```
Shows all routes where origin = Bangalore

#### 2. Update Schedule Timings
```
PUT /api/schedules/:id
{
  "departure_time": "05:30:00",  // Changed from 05:00
  "arrival_time": "08:30:00"     // Auto-calculated or manual
}
```
✅ **Auto-updates in**:
- User timetable (next refresh)
- Driver assignments
- Bus tracking

#### 3. Add New Schedule/Bus
```
POST /api/depot/create-schedule
{
  "route_id": "R001",
  "bus_id": 26,
  "driver_id": 10,
  "departure_time": "10:00:00",
  "arrival_time": "13:00:00"
}
```
Creates new schedule → auto-adds to user timetable

#### 4. Reassign Driver
```
POST /api/depot/reassign-driver
{
  "assignment_id": 501,
  "new_driver_id": 11
}
```
Changes driver in `driver_assignments` table
✅ **Shows in**:
- User timetable (updated driver name)
- Driver's dashboard (new trip added)
- Depot admin view (confirmed)

#### 5. Transfer Bus Between Routes
```
POST /api/depot/reassign-bus
{
  "assignment_id": 501,
  "new_bus_id": 26
}
```
Changes bus in `driver_assignments`
✅ **Updates**:
- User timetable (new bus number)
- Bus tracking (tracks new bus)
- Route assignments

---

## 2. DRIVER WORKFLOW

### A. Driver Dashboard - Location + Assignment-Based

**Endpoint**: `GET /api/assignments/driver/assignments?assigned_date=2026-01-17`

**Returns Today's Trips** (from `driver_assignments` table):
```json
{
  "driver": {
    "id": 10,
    "name": "Rajesh Kumar",
    "depot": "Bangalore Central",
    "phone": "9876543210"
  },
  "today_assignments": [
    {
      "assignment_id": 501,
      "schedule_id": 101,
      "status": "ASSIGNED",
      "route_number": "R001",
      "origin": "Bangalore",
      "destination": "Mysore",
      "bus_number": "KA-5000",
      "departure_time": "05:00:00",
      "arrival_time": "08:00:00",
      "distance": 140,
      "stops": [
        {
          "stop_order": 0,
          "stopName": "Bangalore Central",
          "estimatedMinutesFromOrigin": 0
        },
        {
          "stop_order": 1,
          "stopName": "Bidadi",
          "estimatedMinutesFromOrigin": 25
        }
      ],
      "trip_number": 1,
      "crowd_level": "MEDIUM"
    },
    {
      "assignment_id": 502,
      "schedule_id": 102,
      "status": "ASSIGNED",
      "route_number": "R001",
      "origin": "Mysore",
      "destination": "Bangalore",
      "bus_number": "KA-5001",
      "departure_time": "09:00:00",
      "arrival_time": "12:00:00",
      "stops": [...],
      "trip_number": 2
    }
  ],
  "total_trips_today": 6,
  "rest_periods": [
    {
      "from": "08:05",
      "to": "09:00",
      "duration_minutes": 55,
      "note": "Buffer after trip 1"
    }
  ]
}
```

### B. Driver Actions

#### 1. Start Trip
```
POST /api/assignments/driver/assignment/:id/start
```
Sets status to `IN_PROGRESS`
✅ **Shows in**:
- User tracking (bus now "In Transit")
- Bus tracking API (live location)
- Depot admin view (trip started)

#### 2. Update Location During Trip
```
POST /api/tracking/bus/:bus_id/update
{
  "latitude": 12.95,
  "longitude": 77.60,
  "current_location_name": "Ramanagara"
}
```
✅ **Live updates in**:
- User bus tracking (real-time map)
- Depot admin tracking
- Route progress

#### 3. Complete Trip
```
POST /api/assignments/driver/assignment/:id/complete
```
Sets status to `COMPLETED`
✅ **Updates**:
- User timetable (shows ✓ Completed)
- Depot admin view
- Trip statistics

#### 4. Mark Stop Arrival
```
POST /api/assignments/driver/assignment/:id/stop/:stop_order/arrive
{
  "passengers_boarded": 25,
  "passengers_alighted": 5
}
```
✅ **Updates**:
- Schedule stops tracking
- Crowd level calculation
- User app (real-time progress)

---

## 3. USER TIMETABLE - Real-Time Updates

### A. User Searches Route
**Endpoint**: `GET /api/routes/search?origin=Bangalore&destination=Mysore`

Returns all routes with **current** assignments:

```json
{
  "directRoutes": [
    {
      "routeId": "R001",
      "origin": "Bangalore",
      "destination": "Mysore",
      "distance": 140,
      "schedules": [
        {
          "schedule_id": 101,
          "bus_number": "KA-5000",
          "bus_type": "NORMAL",
          "departure_time": "05:00:00",    // From schedule
          "arrival_time": "08:00:00",      // From schedule
          "driver_name": "Rajesh Kumar",   // From CURRENT assignment
          "driver_id": 10,                 // From CURRENT assignment
          "stops": 7,
          "crowd_level": "MEDIUM",
          "status": "ASSIGNED"              // From assignment status
        }
      ]
    }
  ]
}
```

### B. User Books Ticket
Books based on current driver + schedule
✅ **Ticket shows**:
- Current assigned driver
- Current assigned bus
- Timetable from schedule
- All stops with timings

### C. Auto-Updates When Depot Admin Changes
1. **Depot Admin changes driver** → `driver_assignments` updated
2. Backend API fetches **latest** driver from assignment
3. User app refreshes → shows new driver name
4. Ticket auto-updates with new driver info

### D. Auto-Updates When Driver Makes Changes
1. **Driver marks trip complete** → status = `COMPLETED`
2. User app polling `/api/routes/search` → status shows ✓
3. **Driver updates location** → tracking API updated
4. User tracking map refreshes → live location

---

## 4. SUPER ADMIN WORKFLOW

### A. View All Depots
```
GET /api/depots
```
Returns all 15 depots with summary:
```json
[
  {
    "id": 1,
    "name": "Bangalore Central Depot",
    "location": "Bangalore",
    "drivers_count": 1,
    "buses_count": 4,
    "active_trips_today": 6,
    "completed_trips": 0
  }
]
```

### B. Manage Users
```
GET /api/users?role=driver,depot_admin&depot_id=1
```
Shows all drivers and admins for each depot

### C. Track All Buses in Real-Time
```
GET /api/tracking/all-buses?date=2026-01-17
```
Shows live location of all buses across all depots:
```json
[
  {
    "depot": "Bangalore",
    "bus_number": "KA-5000",
    "route": "Bangalore→Mysore",
    "driver": "Rajesh Kumar",
    "current_location": "Ramanagara",
    "status": "IN_TRANSIT",
    "progress": 35,
    "passengers": 42
  }
]
```

### D. View Reports
```
GET /api/reports/daily?date=2026-01-17&depot_id=all
```
Returns:
- Trips completed: 150
- On-time: 98%
- Drivers active: 15
- Buses active: 64
- Passengers served: 3200

---

## 5. TIMETABLE SYNCHRONIZATION

### Master Data Flow

```
┌─────────────────────────────────────────────────────┐
│  SCHEDULES TABLE (Static: times, routes, stops)    │
│  - schedule_id, route_id, departure_time, ...      │
└────────────┬──────────────────────────────────────────┘
             │
             ├─→ ROUTES (origin, destination, distance)
             │
             ├─→ ROUTE_STOPS (all stops with timings)
             │
             └─→ BUSES (bus_number, capacity, type)

┌─────────────────────────────────────────────────────┐
│  DRIVER_ASSIGNMENTS (Dynamic: today's assignments) │
│  - assignment_id, driver_id, bus_id, status, date  │
└────────────┬──────────────────────────────────────────┘
             │
             └─→ Joins with SCHEDULES to get:
                 - Current driver (overrides schedule)
                 - Current bus (overrides schedule)
                 - Assignment status (ASSIGNED/IN_PROGRESS/COMPLETED)

┌─────────────────────────────────────────────────────┐
│  USER TIMETABLE (Merged View)                       │
│  - Route from SCHEDULE                              │
│  - Times from SCHEDULE                              │
│  - Driver from ASSIGNMENT (real-time!)             │
│  - Bus from ASSIGNMENT (real-time!)                │
│  - Status from ASSIGNMENT (real-time!)             │
└─────────────────────────────────────────────────────┘
```

### When Depot Admin Updates

```
ACTION: Depot admin updates schedule times
  ↓
UPDATE: schedules table (departure_time, arrival_time)
  ↓
NEXT: GET /api/schedules?assigned_date=TODAY
  ↓
RESULT: User timetable shows new times (auto-refresh)
```

### When Depot Admin Reassigns Driver

```
ACTION: Depot admin reassigns driver in assignment
  ↓
UPDATE: driver_assignments (driver_id = new_driver)
  ↓
NEXT: GET /api/routes/search or /api/schedules
  ↓
JOIN: Schedules + Assignments → shows new driver
  ↓
RESULT: User timetable shows new driver name (auto-refresh)
```

### When Driver Updates Location

```
ACTION: Driver posts location update
  ↓
UPDATE: bus_tracking (latitude, longitude, current_location_name)
  ↓
NEXT: GET /api/tracking/tracking/:route_id
  ↓
RESULT: User tracking map shows live location (real-time)
```

---

## 6. DATABASE RELATIONSHIP

```
Users
├── driver (depot_id = Bangalore)
├── depot_admin (depot_id = Bangalore)
└── super_admin (depot_id = NULL)

Depots
├── Bangalore (id=1)
├── Mysore (id=2)
└── 13 others

Routes (26 routes)
├── R001: Bangalore→Mysore (140km)
├── R002: Mysore→Bangalore (140km)
└── others

Route_Stops (7 stops per route)
├── R001: Bangalore → Bidadi → Ramanagara → ... → Mysore

Buses (64 buses)
├── KA-5000 (depot_id=1, route_id=R001)
├── KA-5001 (depot_id=1, route_id=R001)
└── others

Schedules (384 schedules)
├── id=101: route_id=R001, departure=05:00, arrival=08:00, depot_id=1
├── id=102: route_id=R001, departure=09:00, arrival=12:00, depot_id=1
└── others

Driver_Assignments (858 assignments today)
├── assignment_id=501: driver_id=10, schedule_id=101, bus_id=25, date=TODAY
├── assignment_id=502: driver_id=10, schedule_id=102, bus_id=26, date=TODAY
└── others

Bus_Tracking (real-time)
├── bus_id=25, latitude=12.95, longitude=77.60, status=IN_TRANSIT

Schedule_Stops_Tracking
├── schedule_id=101, stop_order=1, actual_arrival=05:25, passengers_boarded=30
└── others
```

---

## 7. API ENDPOINTS SUMMARY

### Depot Admin
```
GET  /api/depot/overview              - Dashboard
GET  /api/depot/drivers               - List drivers
GET  /api/depot/buses                 - List buses
GET  /api/depot/today-schedule        - Today's schedule
POST /api/depot/reassign-driver       - Change driver
POST /api/depot/update-schedule       - Update times
GET  /api/depot/available-routes      - Routes available
POST /api/depot/create-schedule       - Add schedule
```

### Driver
```
GET  /api/assignments/driver/assignments           - My trips today
GET  /api/assignments/driver/assignment/:id        - Trip details
POST /api/assignments/driver/assignment/:id/start  - Start trip
POST /api/assignments/driver/assignment/:id/complete - End trip
```

### User
```
GET  /api/routes/search               - Search routes
GET  /api/schedules                   - View timetable
GET  /api/tracking/tracking/:routeId  - Live bus tracking
GET  /api/route-stops/:routeId        - All stops
```

### Super Admin
```
GET  /api/depots                      - All depots
GET  /api/users                       - All users
GET  /api/tracking/all-buses          - All buses tracking
GET  /api/reports/daily               - Reports
```

---

## 8. IMPLEMENTATION CHECKLIST

### Backend
- [x] Schedules API with assignment JOIN
- [x] Driver assignments table and endpoints
- [x] Depot admin endpoints (reassign, update schedule)
- [x] Route-based filtering
- [x] Location-based filtering (depot_id)
- [ ] Real-time assignment updates (WebSocket)
- [ ] Bus tracking live updates
- [ ] Report generation

### Frontend
- [ ] **Depot Admin**: Location-specific dashboard with update controls
- [ ] **Driver**: Show assignments from table (not just schedule)
- [ ] **User**: Timetable joins with assignments for current driver/bus
- [ ] **Super Admin**: Multi-depot view and controls
- [ ] **Real-time**: Auto-refresh on updates
- [ ] **Tracking**: Live bus position from tracking table

---

## 9. REAL-WORLD EXAMPLE

### Scenario: Bangalore Depot Admin Updates Route Timing

**Current State (05:00 departure)**:
- User app shows: Bangalore→Mysore at 05:00, Driver: Rajesh Kumar
- Driver receives: Trip 1 at 05:00

**Depot Admin Action** (14:00):
```
UPDATE schedules SET departure_time = '05:30:00' WHERE id = 101;
```

**Immediate Results**:
1. ✅ User app (next refresh) shows: 05:30 departure
2. ✅ Driver app still shows: 05:00 (already assigned, won't change mid-day)
3. ✅ Tomorrow's assignments use: 05:30

**Driver Action** (05:30):
```
POST /api/assignments/driver/assignment/501/start
```

**Real-time Results**:
1. ✅ User tracking shows: "In Transit"
2. ✅ Depot tracking shows: Rajesh Kumar "In Transit"
3. ✅ Bus shows live location when driver posts update

**Tomorrow** (Same route, next day):
- New assignment created with: 05:30 departure (from updated schedule)
- New driver assigned based on availability
- User timetable shows: 05:30, new driver name

---

## 10. NEXT STEPS

1. **Implement WebSocket** for real-time updates
2. **Add assignment validation** (no overlapping trips)
3. **Create Super Admin Dashboard** with all controls
4. **Add Reports** (daily statistics, driver performance)
5. **Mobile app optimization** (polling vs WebSocket)
6. **Testing**: All workflows end-to-end

---

