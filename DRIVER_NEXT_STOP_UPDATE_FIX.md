# DRIVER NEXT STOP UPDATE BUG FIX GUIDE

## Problem Description
When driver updates the next stop, only the location coordinates are being updated. The next stop field is not being saved or reflected in the active trip record.

---

## Root Cause Analysis

**Issue:** Location update and next stop update are being handled by separate API calls, but the next stop update is either:
1. Not being sent to the backend
2. Being overwritten by the continuous location updates
3. Not being properly synchronized in the database
4. Frontend state not being refreshed after update

**Affected Workflows:**
- Driver selects route
- Driver starts trip
- During trip, driver updates next stop
- Location keeps updating but next stop remains unchanged

---

## SOLUTION 1: FRONTEND FIX (Flutter Driver App)

### Issue: State Management Problem

**File:** `lib/screens/driver/active_trip_screen.dart`

**Problem:** The next stop update state is not being properly managed when location updates are happening simultaneously.

**Current Code (Buggy):**
```dart
// Location update timer
_locationTimer = Timer.periodic(Duration(seconds: 10), (timer) {
  _updateDriverLocation();
  // Next stop state gets lost here because location update doesn't refresh it
});

// Next stop update button
void _updateNextStop() {
  // Only sends next stop, but location timer might override state
  _tripService.updateActiveTrip(
    tripId: _activeTrip.id,
    nextStop: _selectedNextStop,
  );
}
```

**Fixed Code:**

```dart
// File: lib/screens/driver/active_trip_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class ActiveTripScreen extends StatefulWidget {
  @override
  _ActiveTripScreenState createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen> {
  late Timer _locationTimer;
  late Timer _stateRefreshTimer;
  
  ActiveTrip? _activeTrip;
  String? _selectedNextStop;
  bool _isUpdatingNextStop = false;
  
  @override
  void initState() {
    super.initState();
    _startLocationUpdates();
    _startStateRefresh(); // NEW: Refresh state periodically
  }

  // FIX 1: Combined update method
  Future<void> _updateTripState({
    String? nextStop,
    String? crowdLevel,
  }) async {
    try {
      // Build payload with all fields that need updating
      final payload = <String, dynamic>{
        'trip_id': _activeTrip!.id,
        'bus_id': _activeTrip!.busId,
        'driver_id': _activeTrip!.driverId,
        'current_lat': _currentLat,
        'current_lng': _currentLng,
        'status': 'IN_PROGRESS',
      };

      // Add optional fields only if they're being updated
      if (nextStop != null) {
        payload['next_stop'] = nextStop;
      }
      if (crowdLevel != null) {
        payload['crowd_level'] = crowdLevel;
      }

      // Single API call with all data
      final response = await _tripService.updateActiveTrip(payload);

      if (response['success']) {
        // Update local state
        setState(() {
          if (nextStop != null) {
            _activeTrip = _activeTrip!.copyWith(nextStop: nextStop);
          }
          if (crowdLevel != null) {
            _activeTrip = _activeTrip!.copyWith(crowdLevel: crowdLevel);
          }
        });

        // Show confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Next stop updated to: $nextStop'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      print('Error updating trip state: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update next stop'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // FIX 2: Location update without overwriting next stop
  Future<void> _updateDriverLocation() async {
    try {
      // Preserve the current next stop value
      final payload = <String, dynamic>{
        'trip_id': _activeTrip!.id,
        'bus_id': _activeTrip!.busId,
        'driver_id': _activeTrip!.driverId,
        'current_lat': _currentLat,
        'current_lng': _currentLng,
        'status': 'IN_PROGRESS',
        'next_stop': _activeTrip!.nextStop, // IMPORTANT: Preserve next stop
      };

      final response = await _tripService.updateActiveTrip(payload);

      if (response['success']) {
        // Update map location
        setState(() {
          // Don't update next stop here, only coordinates
          _activeTrip = _activeTrip!.copyWith(
            currentLat: _currentLat,
            currentLng: _currentLng,
            // Keep the next stop from previous state
          );
        });
      }
    } catch (e) {
      print('Error updating location: $e');
    }
  }

  // FIX 3: Periodic state refresh from server
  void _startStateRefresh() {
    _stateRefreshTimer = Timer.periodic(Duration(seconds: 30), (_) async {
      try {
        // Fetch latest state from server to ensure sync
        final latestTrip = await _tripService.getActiveTrip(_activeTrip!.id);
        setState(() {
          _activeTrip = latestTrip;
        });
      } catch (e) {
        print('Error refreshing state: $e');
      }
    });
  }

  // FIX 4: Next stop update button
  void _handleNextStopChange(String newStop) async {
    setState(() {
      _isUpdatingNextStop = true;
    });

    await _updateTripState(nextStop: newStop);

    setState(() {
      _isUpdatingNextStop = false;
      _selectedNextStop = newStop;
    });
  }

  @override
  void dispose() {
    _locationTimer.cancel();
    _stateRefreshTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Active Trip'),
      ),
      body: _activeTrip == null
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Current location display
                  Card(
                    margin: EdgeInsets.all(16),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Location',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 12),
                          Text('Latitude: ${_activeTrip!.currentLat}'),
                          Text('Longitude: ${_activeTrip!.currentLng}'),
                        ],
                      ),
                    ),
                  ),

                  // Next stop selector
                  Card(
                    margin: EdgeInsets.all(16),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Next Stop',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 12),
                          // Display current next stop
                          Container(
                            padding: EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              border: Border.all(
                                color: Colors.blue,
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _activeTrip!.nextStop ?? 'Not selected',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade800,
                              ),
                            ),
                          ),
                          SizedBox(height: 12),
                          // Dropdown to select new next stop
                          _buildNextStopDropdown(),
                          SizedBox(height: 12),
                          // Update button
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isUpdatingNextStop
                                  ? null
                                  : () {
                                      if (_selectedNextStop != null) {
                                        _handleNextStopChange(
                                          _selectedNextStop!,
                                        );
                                      }
                                    },
                              child: _isUpdatingNextStop
                                  ? SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Text('UPDATE NEXT STOP'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Crowd level selector
                  Card(
                    margin: EdgeInsets.all(16),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Crowd Level',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 12),
                          SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'LOW',
                                label: Text('Low'),
                                icon: Icon(Icons.people),
                              ),
                              ButtonSegment(
                                value: 'MEDIUM',
                                label: Text('Medium'),
                                icon: Icon(Icons.people),
                              ),
                              ButtonSegment(
                                value: 'HIGH',
                                label: Text('High'),
                                icon: Icon(Icons.people),
                              ),
                            ],
                            selected: {_activeTrip!.crowdLevel ?? 'LOW'},
                            onSelectionChanged: (Set<String> newSelection) {
                              _updateTripState(
                                crowdLevel: newSelection.first,
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  // End trip button
                  Padding(
                    padding: EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _endTrip,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                        child: Text('END TRIP'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildNextStopDropdown() {
    return DropdownButtonFormField<String>(
      value: _selectedNextStop,
      hint: Text('Select next stop'),
      items: _activeTrip!.routeStops
          .map((stop) => DropdownMenuItem(
                value: stop.name,
                child: Text(stop.name),
              ))
          .toList(),
      onChanged: (value) {
        setState(() {
          _selectedNextStop = value;
        });
      },
      decoration: InputDecoration(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  void _startLocationUpdates() {
    _locationTimer = Timer.periodic(Duration(seconds: 10), (timer) {
      _updateDriverLocation();
    });
  }

  Future<void> _endTrip() async {
    // Implementation for ending trip
  }
}
```

---

## SOLUTION 2: BACKEND FIX (Node.js/Express)

### Issue: API not handling combined updates properly

**File:** `backend/routes/trips.js`

**Problem:** The update endpoint is overwriting fields or not properly merging data.

**Current Code (Buggy):**
```javascript
// Only updates fields that are sent, but doesn't preserve others
router.post('/update-active-trip', async (req, res) => {
  const { trip_id, current_lat, current_lng, next_stop } = req.body;
  
  try {
    await db.query(
      'UPDATE active_trips SET current_lat = ?, current_lng = ? WHERE id = ?',
      [current_lat, current_lng, trip_id]
    );
    
    if (next_stop) {
      await db.query(
        'UPDATE active_trips SET next_stop = ? WHERE id = ?',
        [next_stop, trip_id]
      );
    }
    
    res.json({ success: true });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
```

**Fixed Code:**

```javascript
// File: backend/routes/trips.js

const express = require('express');
const db = require('../db');
const router = express.Router();

// FIX 1: Combined update endpoint
router.post('/update-active-trip', async (req, res) => {
  const {
    trip_id,
    bus_id,
    driver_id,
    current_lat,
    current_lng,
    next_stop,
    crowd_level,
    status,
  } = req.body;

  // Validate required fields
  if (!trip_id || current_lat === undefined || current_lng === undefined) {
    return res.status(400).json({
      success: false,
      error: 'Missing required fields: trip_id, current_lat, current_lng',
    });
  }

  try {
    // FIX: Single query that updates all fields at once
    let updateFields = [
      'current_lat = ?',
      'current_lng = ?',
      'updated_at = NOW()',
    ];
    let updateValues = [current_lat, current_lng];

    // Add optional fields if provided
    if (next_stop !== undefined && next_stop !== null) {
      updateFields.push('next_stop = ?');
      updateValues.push(next_stop);
    }

    if (crowd_level !== undefined && crowd_level !== null) {
      updateFields.push('crowd_level = ?');
      updateValues.push(crowd_level);
    }

    if (status !== undefined && status !== null) {
      updateFields.push('status = ?');
      updateValues.push(status);
    }

    // Add trip_id to where clause
    updateValues.push(trip_id);

    // Single atomic update
    const query = `
      UPDATE active_trips
      SET ${updateFields.join(', ')}
      WHERE id = ?
    `;

    const result = await db.query(query, updateValues);

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        error: 'Active trip not found',
      });
    }

    // FIX: Fetch and return updated record to confirm all fields
    const [updatedTrip] = await db.query(
      'SELECT * FROM active_trips WHERE id = ?',
      [trip_id]
    );

    res.json({
      success: true,
      message: 'Trip updated successfully',
      trip: updatedTrip[0],
    });
  } catch (error) {
    console.error('Error updating active trip:', error);
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

// FIX 2: Separate endpoint for next stop (for explicit updates)
router.post('/update-next-stop', async (req, res) => {
  const { trip_id, next_stop } = req.body;

  if (!trip_id || !next_stop) {
    return res.status(400).json({
      success: false,
      error: 'Missing required fields: trip_id, next_stop',
    });
  }

  try {
    const result = await db.query(
      `
      UPDATE active_trips
      SET next_stop = ?, updated_at = NOW()
      WHERE id = ?
      `,
      [next_stop, trip_id]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        success: false,
        error: 'Active trip not found',
      });
    }

    // Fetch updated trip
    const [updatedTrip] = await db.query(
      'SELECT * FROM active_trips WHERE id = ?',
      [trip_id]
    );

    res.json({
      success: true,
      message: 'Next stop updated successfully',
      trip: updatedTrip[0],
    });
  } catch (error) {
    console.error('Error updating next stop:', error);
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

// FIX 3: Get current active trip state
router.get('/active-trip/:trip_id', async (req, res) => {
  const { trip_id } = req.params;

  try {
    const [trip] = await db.query(
      `
      SELECT 
        at.*,
        b.bus_number,
        r.route_name,
        d.driver_name
      FROM active_trips at
      LEFT JOIN buses b ON at.bus_id = b.id
      LEFT JOIN routes r ON b.route_id = r.id
      LEFT JOIN drivers d ON at.driver_id = d.id
      WHERE at.id = ?
      `,
      [trip_id]
    );

    if (trip.length === 0) {
      return res.status(404).json({
        success: false,
        error: 'Active trip not found',
      });
    }

    res.json({
      success: true,
      trip: trip[0],
    });
  } catch (error) {
    console.error('Error fetching active trip:', error);
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

// FIX 4: Bulk location update for multiple drivers
router.post('/batch-update-locations', async (req, res) => {
  const { updates } = req.body; // Array of {trip_id, lat, lng, next_stop, ...}

  if (!Array.isArray(updates) || updates.length === 0) {
    return res.status(400).json({
      success: false,
      error: 'Invalid updates array',
    });
  }

  try {
    let successCount = 0;
    let errorCount = 0;

    for (const update of updates) {
      try {
        const {
          trip_id,
          current_lat,
          current_lng,
          next_stop,
          crowd_level,
        } = update;

        let updateFields = ['current_lat = ?', 'current_lng = ?', 'updated_at = NOW()'];
        let updateValues = [current_lat, current_lng];

        if (next_stop !== undefined && next_stop !== null) {
          updateFields.push('next_stop = ?');
          updateValues.push(next_stop);
        }

        if (crowd_level !== undefined && crowd_level !== null) {
          updateFields.push('crowd_level = ?');
          updateValues.push(crowd_level);
        }

        updateValues.push(trip_id);

        const query = `
          UPDATE active_trips
          SET ${updateFields.join(', ')}
          WHERE id = ?
        `;

        const result = await db.query(query, updateValues);

        if (result.affectedRows > 0) {
          successCount++;
        }
      } catch (err) {
        console.error('Error in batch update:', err);
        errorCount++;
      }
    }

    res.json({
      success: true,
      message: `Updated ${successCount} trips, ${errorCount} failed`,
      successCount,
      errorCount,
    });
  } catch (error) {
    console.error('Error in batch update:', error);
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

module.exports = router;
```

---

## SOLUTION 3: DATABASE SCHEMA CHECK

### Verify active_trips table has all required columns

**File:** Check/Create proper schema:

```sql
-- Verify or create active_trips table with all required fields
CREATE TABLE IF NOT EXISTS active_trips (
  id INT PRIMARY KEY AUTO_INCREMENT,
  schedule_id INT NOT NULL,
  bus_id INT NOT NULL,
  driver_id INT NOT NULL,
  trip_date DATE NOT NULL,
  start_time DATETIME,
  end_time DATETIME,
  status VARCHAR(20) DEFAULT 'IN_PROGRESS', -- IN_PROGRESS, COMPLETED, CANCELLED
  current_lat DECIMAL(10, 8),
  current_lng DECIMAL(11, 8),
  next_stop VARCHAR(100),  -- IMPORTANT: This column must exist
  crowd_level VARCHAR(20),  -- LOW, MEDIUM, HIGH
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  
  FOREIGN KEY (schedule_id) REFERENCES schedules(id),
  FOREIGN KEY (bus_id) REFERENCES buses(id),
  FOREIGN KEY (driver_id) REFERENCES drivers(id),
  
  INDEX idx_status (status),
  INDEX idx_trip_date (trip_date),
  INDEX idx_updated (updated_at)
);

-- Add next_stop column if it doesn't exist
ALTER TABLE active_trips ADD COLUMN next_stop VARCHAR(100) AFTER current_lng, ADD COLUMN crowd_level VARCHAR(20) AFTER next_stop;
```

---

## SOLUTION 4: STATE MANAGEMENT SERVICE (Provider)

**File:** `lib/services/trip_service.dart`

```dart
import 'package:flutter/material.dart';

class TripService with ChangeNotifier {
  ActiveTrip? _currentTrip;
  DateTime? _lastNextStopUpdate;
  DateTime? _lastLocationUpdate;

  ActiveTrip? get currentTrip => _currentTrip;

  // Load active trip
  Future<void> loadActiveTrip(int tripId) async {
    try {
      final response = await _apiClient.get('/trips/active-trip/$tripId');
      _currentTrip = ActiveTrip.fromJson(response['trip']);
      notifyListeners();
    } catch (e) {
      print('Error loading active trip: $e');
    }
  }

  // Update location ONLY (preserves next stop)
  Future<bool> updateLocation({
    required double lat,
    required double lng,
  }) async {
    if (_currentTrip == null) return false;

    try {
      final payload = {
        'trip_id': _currentTrip!.id,
        'current_lat': lat,
        'current_lng': lng,
        'next_stop': _currentTrip!.nextStop, // PRESERVE
        'crowd_level': _currentTrip!.crowdLevel, // PRESERVE
      };

      final response = await _apiClient.post('/trips/update-active-trip', payload);

      if (response['success']) {
        _currentTrip = _currentTrip!.copyWith(
          currentLat: lat,
          currentLng: lng,
        );
        _lastLocationUpdate = DateTime.now();
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Error updating location: $e');
    }
    return false;
  }

  // Update next stop (with confirmation)
  Future<bool> updateNextStop(String nextStop) async {
    if (_currentTrip == null) return false;

    try {
      final payload = {
        'trip_id': _currentTrip!.id,
        'next_stop': nextStop,
      };

      final response = await _apiClient.post('/trips/update-next-stop', payload);

      if (response['success']) {
        _currentTrip = _currentTrip!.copyWith(nextStop: nextStop);
        _lastNextStopUpdate = DateTime.now();
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Error updating next stop: $e');
    }
    return false;
  }

  // Update crowd level
  Future<bool> updateCrowdLevel(String crowdLevel) async {
    if (_currentTrip == null) return false;

    try {
      final payload = {
        'trip_id': _currentTrip!.id,
        'crowd_level': crowdLevel,
      };

      final response = await _apiClient.post('/trips/update-active-trip', payload);

      if (response['success']) {
        _currentTrip = _currentTrip!.copyWith(crowdLevel: crowdLevel);
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Error updating crowd level: $e');
    }
    return false;
  }

  // Refresh trip state from server
  Future<void> refreshTripState() async {
    if (_currentTrip == null) return;

    try {
      final response = await _apiClient.get('/trips/active-trip/${_currentTrip!.id}');
      _currentTrip = ActiveTrip.fromJson(response['trip']);
      notifyListeners();
    } catch (e) {
      print('Error refreshing trip state: $e');
    }
  }
}

// Model
class ActiveTrip {
  final int id;
  final int scheduleId;
  final int busId;
  final int driverId;
  final double currentLat;
  final double currentLng;
  final String? nextStop;
  final String? crowdLevel;
  final String status;
  final List<RouteStop> routeStops;

  ActiveTrip({
    required this.id,
    required this.scheduleId,
    required this.busId,
    required this.driverId,
    required this.currentLat,
    required this.currentLng,
    this.nextStop,
    this.crowdLevel,
    required this.status,
    required this.routeStops,
  });

  ActiveTrip copyWith({
    int? id,
    int? scheduleId,
    int? busId,
    int? driverId,
    double? currentLat,
    double? currentLng,
    String? nextStop,
    String? crowdLevel,
    String? status,
    List<RouteStop>? routeStops,
  }) {
    return ActiveTrip(
      id: id ?? this.id,
      scheduleId: scheduleId ?? this.scheduleId,
      busId: busId ?? this.busId,
      driverId: driverId ?? this.driverId,
      currentLat: currentLat ?? this.currentLat,
      currentLng: currentLng ?? this.currentLng,
      nextStop: nextStop ?? this.nextStop,
      crowdLevel: crowdLevel ?? this.crowdLevel,
      status: status ?? this.status,
      routeStops: routeStops ?? this.routeStops,
    );
  }

  factory ActiveTrip.fromJson(Map<String, dynamic> json) {
    return ActiveTrip(
      id: json['id'],
      scheduleId: json['schedule_id'],
      busId: json['bus_id'],
      driverId: json['driver_id'],
      currentLat: double.parse(json['current_lat'].toString()),
      currentLng: double.parse(json['current_lng'].toString()),
      nextStop: json['next_stop'],
      crowdLevel: json['crowd_level'],
      status: json['status'],
      routeStops: json['route_stops'] != null
          ? (json['route_stops'] as List)
              .map((s) => RouteStop.fromJson(s))
              .toList()
          : [],
    );
  }
}
```

---

## SOLUTION 5: TESTING CHECKLIST

### Verify Fix Works

```
1. Driver Login & Start Trip
   [ ] Login successfully
   [ ] View active trip dashboard
   [ ] Location updates visible on map
   [ ] Next stop shows current value

2. Update Next Stop
   [ ] Select new next stop from dropdown
   [ ] Click "UPDATE NEXT STOP"
   [ ] Toast shows "Next stop updated to: [Stop Name]"
   [ ] UI shows updated next stop immediately
   [ ] Next stop persists after location update (10 sec)
   [ ] Next stop visible after 30-sec state refresh

3. Location Updates Continue
   [ ] Location updates every 10 seconds
   [ ] Coordinates change on map
   [ ] Next stop remains unchanged
   [ ] Database shows both fields updated

4. Verify Database
   [ ] Check active_trips table has correct columns
   [ ] Verify next_stop value is saved
   [ ] Verify current_lat/lng are current
   [ ] Check updated_at timestamp

5. API Response Validation
   [ ] GET /trips/active-trip/:id returns all fields
   [ ] POST /trips/update-active-trip returns updated trip
   [ ] POST /trips/update-next-stop works independently
```

---

## SOLUTION 6: DEBUG LOGGING

**Add to Frontend:**

```dart
// Enable detailed logging
void _logUpdate(String action, Map<String, dynamic> data) {
  print('=== DRIVER UPDATE LOG ===');
  print('Time: ${DateTime.now()}');
  print('Action: $action');
  print('Data: $data');
  print('Current Trip State: ${_activeTrip?.toJson()}');
  print('=======================');
}

// Call in updates
_logUpdate('LOCATION_UPDATE', {
  'lat': _currentLat,
  'lng': _currentLng,
  'next_stop': _activeTrip!.nextStop,
});
```

**Add to Backend:**

```javascript
// Log all updates
router.post('/update-active-trip', async (req, res) => {
  console.log('=== TRIP UPDATE REQUEST ===');
  console.log('Timestamp:', new Date());
  console.log('Payload:', req.body);
  
  // ... rest of code
  
  console.log('Database Result:', result);
  console.log('=== END UPDATE ===');
});
```

---

## Summary of Fixes

| Issue | Solution | Priority |
|-------|----------|----------|
| Location overwrites next stop | Single atomic update query | HIGH |
| State not persisting | Preserve fields in update payload | HIGH |
| No feedback on update | Show toast/confirmation message | MEDIUM |
| State drift | Periodic refresh from server (30s) | MEDIUM |
| Race conditions | Combined endpoint instead of multiple calls | HIGH |
| Database schema missing field | Add next_stop column if missing | HIGH |

---

## Implementation Order

1. **Backend** (First)
   - Update API endpoints (trips.js)
   - Verify database schema
   - Test API with Postman

2. **Frontend** (Second)
   - Update state management (TripService)
   - Update UI (active_trip_screen.dart)
   - Add state refresh timer

3. **Testing** (Third)
   - Run through checklist
   - Monitor logs
   - Verify database records

