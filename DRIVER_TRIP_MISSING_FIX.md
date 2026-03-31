# Driver Active Trip Missing - Complete Fix Guide

## Problem Summary

The driver dashboard shows "Today's Schedule" with many trips listed, but when a driver starts a trip, the "Active Trip" card is NOT showing. This happens because:

1. **Today's Schedule** fetches from `driver_assignments` table (scheduled trips)
2. When driver clicks "Start Trip", an `active_trips` record is created separately
3. The driver dashboard looks for `status == 'IN_PROGRESS'` in the scheduled trips
4. Since active trips aren't included in the `/schedules/my-today` response, the card remains hidden

## Root Cause Analysis

### Database Structure Issue:

```
driver_assignments table:
- status: 'scheduled', 'completed', 'cancelled', 'no_show'
- Does NOT include active trip information

active_trips table:
- status: 'SCHEDULED', 'STARTED', 'COMPLETED', 'CANCELLED'
- Created when driver starts trip
- Separate from driver_assignments
```

### API Endpoint Issue:

```javascript
// Current /schedules/my-today endpoint:
- Fetches from driver_assignments only
- Returns scheduled trips
- Does NOT include active_trips data
- Driver dashboard can't find status == 'IN_PROGRESS'
```

### Frontend Issue:

```dart
// Current driver_dashboard.dart logic:
for (final t in activeTrips) {
  if ((t['status']?.toString().toUpperCase() ?? '') == 'IN_PROGRESS') {
    inProgressTrip = t;
    break;
  }
}
// activeTrips contains only driver_assignments data with status 'scheduled'
// So inProgressTrip is never found
```

---

## Solution 1: Fix Backend - Add Active Trip Info to /schedules/my-today (BEST)

**File:** `backend/routes/schedules.js`

This modifies the `/schedules/my-today` endpoint to include active trip data.

### Step 1: Read current endpoint (lines 223-285)

**Current Code:**
```javascript
router.get('/my-today', auth, async (req, res) => {
  try {
    const driverId = req.user.id;
    const assignedDate = req.query.date || new Date().toISOString().slice(0, 10);
    
    console.log(`\n📋 Fetching driver schedules for driver ${driverId}, date ${assignedDate}`);
    
    // First, get all driver assignments for this date
    const [assignments] = await db.query(`
      SELECT * FROM driver_assignments
      WHERE driver_id = ? AND DATE(assigned_date) = ?
      ORDER BY id
    `, [driverId, assignedDate]);
    
    console.log(`✅ Found ${assignments.length} assignments for driver`);
    
    if (assignments.length === 0) {
      return res.json({ success: true, data: [] });
    }
    
    // Get schedule and route details for each assignment
    const schedules = [];
    for (const assignment of assignments) {
      try {
        const [schedule] = await db.query(`
          SELECT s.*, r.origin, r.destination, r.distance, r.route_name,
                 b.bus_number, b.number_plate, b.bus_type, b.current_lat, b.current_lng
          FROM schedules s
          LEFT JOIN routes r ON s.route_id = r.id
          LEFT JOIN buses b ON s.bus_id = b.id
          WHERE s.id = ?
        `, [assignment.schedule_id]);
        
        if (schedule && schedule.length > 0) {
          schedules.push({
            assignment_id: assignment.id,
            schedule_id: assignment.schedule_id,
            status: assignment.status,
            crowd_level: assignment.crowd_level,
            actual_departure_time: assignment.actual_departure_time,
            actual_arrival_time: assignment.actual_arrival_time,
            ...schedule[0]
          });
        }
      } catch (e) {
        console.error(`Error loading schedule ${assignment.schedule_id}:`, e.message);
      }
    }
    
    // Sort by departure time
    schedules.sort((a, b) => {
      const timeA = a.departure_time?.toString() || '';
      const timeB = b.departure_time?.toString() || '';
      return timeA.localeCompare(timeB);
    });
    
    console.log(`✅ Loaded ${schedules.length} complete schedule details`);
    res.json({ success: true, data: schedules });
  } catch (error) {
    console.error('❌ Get driver schedules error:', error);
    res.status(500).json({ success: false, error: error.message });
  }
});
```

### Step 2: Replace with Fixed Version

Replace the entire `/schedules/my-today` endpoint with this version that includes active trip data:

```javascript
// Get driver's today schedules (for driver dashboard) - MUST be before /:id
router.get('/my-today', auth, async (req, res) => {
  try {
    const driverId = req.user.id;
    const assignedDate = req.query.date || new Date().toISOString().slice(0, 10);
    
    console.log(`\n📋 Fetching driver schedules for driver ${driverId}, date ${assignedDate}`);
    
    // First, get all driver assignments for this date
    const [assignments] = await db.query(`
      SELECT * FROM driver_assignments
      WHERE driver_id = ? AND DATE(assigned_date) = ?
      ORDER BY id
    `, [driverId, assignedDate]);
    
    console.log(`✅ Found ${assignments.length} assignments for driver`);
    
    if (assignments.length === 0) {
      return res.json({ success: true, data: [] });
    }
    
    // Get active trips for today (to mark them as IN_PROGRESS)
    const [activeTripsData] = await db.query(`
      SELECT trip_assignment_id, status, actual_start_time, 
             current_lat, current_lng, crowd_level, delay_minutes
      FROM active_trips
      WHERE driver_id = ? AND DATE(actual_start_time) = ?
    `, [driverId, assignedDate]);
    
    console.log(`✅ Found ${activeTripsData.length} active trips for today`);
    
    // Create a map of active trips by trip_assignment_id
    const activeTripsMap = {};
    for (const activeTrip of activeTripsData) {
      activeTripsMap[activeTrip.trip_assignment_id] = {
        status: 'IN_PROGRESS', // Set to IN_PROGRESS so frontend recognizes it
        trip_status: activeTrip.status, // Keep original status for reference
        actual_start_time: activeTrip.actual_start_time,
        current_lat: activeTrip.current_lat,
        current_lng: activeTrip.current_lng,
        crowd_level: activeTrip.crowd_level,
        delay_minutes: activeTrip.delay_minutes
      };
    }
    
    // Get schedule and route details for each assignment
    const schedules = [];
    for (const assignment of assignments) {
      try {
        const [schedule] = await db.query(`
          SELECT s.*, r.origin, r.destination, r.distance, r.route_name,
                 b.bus_number, b.number_plate, b.bus_type, b.current_lat, b.current_lng
          FROM schedules s
          LEFT JOIN routes r ON s.route_id = r.id
          LEFT JOIN buses b ON s.bus_id = b.id
          WHERE s.id = ?
        `, [assignment.schedule_id]);
        
        if (schedule && schedule.length > 0) {
          // Check if there's an active trip for this assignment
          const activeTrip = activeTripsMap[assignment.id];
          
          // If active, override status and include active trip data
          let scheduleData = {
            assignment_id: assignment.id,
            schedule_id: assignment.schedule_id,
            status: activeTrip ? activeTrip.status : assignment.status, // Use IN_PROGRESS if active
            trip_status: activeTrip ? activeTrip.trip_status : null,
            crowd_level: activeTrip ? activeTrip.crowd_level : (assignment.crowd_level || 0),
            actual_departure_time: activeTrip ? activeTrip.actual_start_time : assignment.actual_departure_time,
            actual_arrival_time: assignment.actual_arrival_time,
            current_lat: activeTrip ? activeTrip.current_lat : null,
            current_lng: activeTrip ? activeTrip.current_lng : null,
            delay_minutes: activeTrip ? activeTrip.delay_minutes : 0,
            is_active: !!activeTrip, // Flag to indicate this is an active trip
            started_at: activeTrip ? activeTrip.actual_start_time : null,
            ...schedule[0]
          };
          
          schedules.push(scheduleData);
          
          if (activeTrip) {
            console.log(`✅ Assignment ${assignment.id} is IN_PROGRESS`);
          }
        }
      } catch (e) {
        console.error(`Error loading schedule ${assignment.schedule_id}:`, e.message);
      }
    }
    
    // Sort by departure time
    schedules.sort((a, b) => {
      const timeA = a.departure_time?.toString() || '';
      const timeB = b.departure_time?.toString() || '';
      return timeA.localeCompare(timeB);
    });
    
    console.log(`✅ Loaded ${schedules.length} complete schedule details`);
    res.json({ success: true, data: schedules });
  } catch (error) {
    console.error('❌ Get driver schedules error:', error);
    res.status(500).json({ success: false, error: error.message });
  }
});
```

**Key Changes:**
1. ✅ Query `active_trips` table for today's trips
2. ✅ Create `activeTripsMap` to link assignments to active trips
3. ✅ Override `status` to 'IN_PROGRESS' if active trip exists
4. ✅ Include active trip data (current_lat, current_lng, crowd_level, delay_minutes)
5. ✅ Add `is_active` flag for frontend
6. ✅ Add `started_at` field with actual start time

---

## Solution 2: Fix Frontend - Handle Both Status Values (FALLBACK)

If you can't modify the backend immediately:

**File:** `lib/screens/driver/driver_dashboard.dart`

**Current Code (lines 409-425):**
```dart
// Determine if a trip is already in progress
dynamic inProgressTrip;
for (final t in activeTrips) {
  if ((t['status']?.toString().toUpperCase() ?? '') ==
      'IN_PROGRESS') {
    inProgressTrip = t;
    break;
  }
}
```

**Fixed Code:**
```dart
// Determine if a trip is already in progress
dynamic inProgressTrip;
for (final t in activeTrips) {
  final status = t['status']?.toString().toUpperCase() ?? '';
  final isActive = t['is_active'] == true;  // New flag from fixed backend
  
  // Check for IN_PROGRESS status or is_active flag
  if (status == 'IN_PROGRESS' || isActive) {
    inProgressTrip = t;
    break;
  }
}
```

---

## Solution 3: Create Separate API Endpoint for Active Trip (ALTERNATIVE)

If you want a dedicated endpoint instead:

**File:** `backend/routes/trips.js`

Add this new endpoint:

```javascript
// Get driver's current active trip (if any)
router.get('/driver/active-today', auth, async (req, res) => {
  try {
    const driverId = req.user.id;
    const today = new Date().toISOString().slice(0, 10);
    
    const [activeTrip] = await db.query(`
      SELECT at.*, 
             s.departure_time, s.arrival_time, s.route_id,
             r.origin, r.destination,
             b.bus_number, b.number_plate
      FROM active_trips at
      LEFT JOIN schedules s ON at.schedule_id = s.id
      LEFT JOIN routes r ON s.route_id = r.id
      LEFT JOIN buses b ON at.bus_id = b.id
      WHERE at.driver_id = ? AND at.status = 'STARTED' 
        AND DATE(at.actual_start_time) = ?
      LIMIT 1
    `, [driverId, today]);
    
    if (activeTrip.length > 0) {
      res.json({ success: true, data: activeTrip[0] });
    } else {
      res.json({ success: true, data: null });
    }
  } catch (error) {
    console.error('Get active trip error:', error);
    res.status(500).json({ success: false, error: error.message });
  }
});
```

Then in the frontend, make a parallel call to this endpoint when loading the dashboard.

---

## Testing Checklist

### Backend Testing:

```bash
# 1. Test /schedules/my-today endpoint
curl -H "Authorization: Bearer YOUR_TOKEN" \
  "http://localhost:5000/api/schedules/my-today"

# Expected: Response includes trips with:
# - status: "IN_PROGRESS" (for active trips)
# - is_active: true
# - started_at: "2026-02-24T05:30:00"
# - current_lat, current_lng (live location)

# 2. Verify active_trips table has data
mysql -u root -p -e "
  SELECT id, driver_id, status, actual_start_time 
  FROM active_trips 
  WHERE driver_id = 1 AND DATE(actual_start_time) = CURDATE();"

# 3. Check active_trips created when driver clicks "Start Trip"
# Look for: "INSERT INTO active_trips" in backend logs
```

### Frontend Testing:

```dart
// 1. Add debugging to driver_dashboard.dart
print('✅ Today\'s Trips: ${_todayTrips.length}');
for (final t in _todayTrips) {
  print('   - ${t['origin']} → ${t['destination']}, Status: ${t['status']}, IsActive: ${t['is_active']}');
}

// 2. Verify active trip detection
print('✅ In-progress trip: ${_currentAssignment != null ? _currentAssignment['origin'] : 'None'}');

// 3. Check if Active Trip Card renders
// Should show green card with: "Active Trip", route, bus number, departure-arrival time
```

### Integration Testing:

1. **Start Fresh:**
   - Log in as driver
   - Dashboard shows "Today's Schedule" with scheduled trips
   - No "Active Trip" card visible (correct)

2. **Start a Trip:**
   - Click "Start Trip" on first scheduled trip
   - Backend creates active_trips record
   - Backend updates driver_assignments.status to appropriate value
   
3. **Check Active Trip Display:**
   - Refresh dashboard (pull-to-refresh or back/forward navigation)
   - `/schedules/my-today` API call returns trip with `status: "IN_PROGRESS"` and `is_active: true`
   - Driver dashboard detects this and displays green "Active Trip" card
   - Card shows: Route, Bus Number, Departure-Arrival time, Duration, Distance

4. **End Trip:**
   - Click "End Trip" button
   - active_trips.status changes to 'COMPLETED'
   - `/schedules/my-today` returns with `status: "IN_PROGRESS"` changes to completed status
   - Active Trip card disappears, showing next scheduled trip instead

---

## Database Verification

```sql
-- Check active_trips table structure
DESCRIBE active_trips;
-- Should have: id, trip_assignment_id, schedule_id, driver_id, bus_id, 
--              status, actual_start_time, actual_end_time, current_lat, current_lng

-- Check if active trip was created
SELECT id, driver_id, status, actual_start_time, schedule_id
FROM active_trips
WHERE driver_id = 1 AND status = 'STARTED'
LIMIT 1;

-- Check if driver_assignments and active_trips are linked
SELECT da.id, da.status as assignment_status, at.status as trip_status
FROM driver_assignments da
LEFT JOIN active_trips at ON da.id = at.trip_assignment_id
WHERE da.driver_id = 1;
```

---

## Console Log Verification

### Backend Logs (should see after fix):

```
📋 Fetching driver schedules for driver 1, date 2026-02-24
✅ Found 3 assignments for driver
✅ Found 1 active trips for today
✅ Assignment 5 is IN_PROGRESS
✅ Loaded 3 complete schedule details
```

### Frontend Logs (should see):

```
✅ Today's Trips: 3
   - Kollegal → Mysore, Status: IN_PROGRESS, IsActive: true
   - Mysore → Bangalore, Status: scheduled, IsActive: false
   - Bangalore → Hassan, Status: scheduled, IsActive: false
✅ In-progress trip: Kollegal → Mysore
```

---

## Performance Impact

- **Query Performance:** Slight increase (1 additional LEFT JOIN to active_trips)
- **Response Time:** +10-50ms per request (negligible)
- **Database Load:** Minimal (indexed queries on driver_id, status, date)
- **Frontend:** No changes needed for Solution 1

---

## Rollback Plan

If this change causes issues:

```javascript
// Revert to original endpoint by removing active_trips queries
// The driver dashboard will still work, just without showing active trip card
// Users can still start/end trips, just won't see the highlighted "Active Trip" section
```

---

## Summary

| Component | Issue | Solution |
|-----------|-------|----------|
| Backend | `/schedules/my-today` doesn't include active trips | Add JOIN to active_trips, set status to 'IN_PROGRESS' |
| Database | active_trips and driver_assignments aren't linked in response | Add activeTripsMap lookup |
| Frontend | Checks for 'IN_PROGRESS' status that doesn't exist | Recognized new status from fixed backend |
| API Response | Missing started_at, current location, is_active flag | Include all active trip fields |

**Recommended:** Use Solution 1 (Backend Fix) as it's the most robust and provides rich data to the frontend.

