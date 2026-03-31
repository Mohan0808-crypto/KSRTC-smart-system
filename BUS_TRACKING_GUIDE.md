# Bus Tracking Implementation - Quick Start

## 1. Seed Extended Schedules (Every 30 minutes)

Run the extended seeding script to populate the database with frequent bus schedules:

```bash
cd backend
node seed-schedules-extended.js
```

This will create:
- Buses for each route: every 30 minutes from 05:00 to 23:00
- 36 time slots per route × number of routes
- Realistic driver assignments and capacity data

Expected output:
```
✅ Extended Seed Complete!
📊 Summary:
  - Created XXXX buses
  - Created XXXX schedules
  - Time slots per route: 36
  - Routes covered: 12
  - Total schedules: 12 × 36 = 432
```

## 2. Backend Endpoints

### `/api/routes` - Get all routes
```
GET /api/routes
Auth: Required
Response: { success: true, data: [{ id, route_id, origin, destination, ... }] }
```

### `/api/schedules?routeId=X` - Get schedules for a route
```
GET /api/schedules?routeId=1
Auth: Required
Response: { success: true, data: [{ bus_number, bus_type, crowd_level, departure_time, ... }] }
```

### `/api/tracking/:routeId` - Get live bus tracking (NEW)
```
GET /api/tracking/1
Auth: Required
Response: {
  success: true,
  data: {
    route: { id, origin, destination, distance, ... },
    origin: { latitude, longitude, name },
    destination: { latitude, longitude, name },
    stops: [ { latitude, longitude, stopName, stopOrder } ],
    buses: [ 
      {
        busNumber, busType, driverName, status,
        latitude, longitude, progress, crowdLevel
      }
    ]
  }
}
```

## 3. Flutter Screens

### Timetable Screen (`lib/screens/user/time_table_screen.dart`)
- **Search**: Type origin and destination with autocomplete
- **Find Buses**: Click to search for matching route
- **Filters**: Date, Time (shows buses departing after selected time), Bus Type (Express/Non-Express)
- **View on Map**: Opens bus tracking screen

### Journey Planner Screen (`lib/screens/user/journey_planner_screen.dart`)
- Same UI as Timetable
- Identical search, filter, and map functionality

### Bus Tracking Screen (NEW: `lib/screens/user/bus_tracking_screen.dart`)
- Shows all active buses for selected route
- Displays bus status (Scheduled/In Transit/Completed)
- Shows progress percentage (0-100%)
- Real-time location tracking (latitude/longitude)
- Crowd level color coding (Green/Orange/Red)
- Driver information with phone number

## 4. Mock Bus Locations

Currently, bus locations are **mocked** based on:
- Current time vs departure time
- Progress along the route between origin and destination
- Route distance and estimated duration

**To integrate real GPS data**: Update `/api/tracking/:routeId` in `backend/routes/tracking.js`:
- Replace mock location calculation with queries to a GPS tracking table
- Update bus positions in real-time via WebSocket or polling

## 5. Testing Workflow

1. **Run backend**:
   ```bash
   cd backend
   npm start
   ```

2. **Seed data**:
   ```bash
   node seed-schedules-extended.js
   ```

3. **Run Flutter app**:
   ```bash
   flutter run -d windows
   ```

4. **Test flow**:
   - Open **Timetable** or **Journey Planner**
   - Type origin (e.g., "Bangalore") → see autocomplete
   - Type destination (e.g., "Mysore") → see autocomplete
   - Click **Find Buses** → list appears
   - Select filters (time, bus type) → list updates
   - Click **View on Map** → opens tracking screen with live bus data

## 6. Features Implemented

✅ **Location Autocomplete**: Type one letter to suggest all origins/destinations
✅ **Time Filtering**: Show only buses departing at or after selected time
✅ **Bus Type Filtering**: Filter by Express/Non-Express/All
✅ **Date Selection**: Pick travel date (currently for display only)
✅ **Live Bus Tracking**: Shows bus position, status, and progress
✅ **Crowd Level**: Color-coded (Green=Low, Orange=Medium, Red=High)
✅ **Driver Info**: Phone number and name displayed
✅ **Responsive UI**: Works across timetable and journey planner consistently

## 7. API Integration Points

All API calls are made via `ApiService.get()` with `requiresAuth: true`, which handles:
- Authorization headers (token from auth service)
- Error handling
- JSON response parsing

Endpoints called:
- `/routes` - on screen load (once)
- `/schedules?routeId=X` - when user selects a route
- `/tracking/:routeId` - when user clicks "View on Map"

## 8. Future Enhancements

- [ ] Real Google Maps integration (current: placeholder)
- [ ] WebSocket real-time bus location updates
- [ ] Polyline route visualization on map
- [ ] Bus capacity color coding
- [ ] User notifications when bus is near
- [ ] Booking integration
- [ ] Payment gateway
- [ ] Historical trip data
- [ ] Customer ratings and feedback

---

**Contact**: For issues or questions, check backend/server.js and lib/screens/user/*.dart files.
