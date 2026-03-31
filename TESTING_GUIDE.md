# End-to-End Testing Guide - KSRTC Smart Transportation System

## Testing Overview

This guide provides step-by-step instructions to test the complete real-time tracking flow from driver location streaming to user map updates.

## Prerequisites

### 1. Backend Setup
```bash
# Navigate to backend directory
cd backend

# Install dependencies (if not done)
npm install

# Configure database in .env
DB_HOST=localhost
DB_PORT=3306
DB_NAME=ksrtc_smart_transport
DB_USER=root
DB_PASSWORD=root

# Start the server
npm start
```

**Expected Output:**
```
🚀 KSRTC Backend Server running on port 3000
📡 WebSocket server ready
🔗 API URL: http://localhost:3000/api
```

### 2. Database Setup
```sql
-- Create database
CREATE DATABASE IF NOT EXISTS ksrtc_smart_transport;

-- Use database
USE ksrtc_smart_transport;

-- Run schema from backend/config/schema.sql (if available)
-- Or manually create tables as needed
```

### 3. Flutter App Setup
```bash
# Get dependencies
flutter pub get

# Run on Android emulator or physical device
flutter run
```

## Test Scenarios

### Scenario 1: User Registration & Authentication

#### Steps:
1. Launch the app
2. Select "User" role
3. Click "Register" (bottom of login screen)
4. Fill in registration form:
   - Username: `testuser1`
   - Email: `testuser1@example.com`
   - Password: `Test@123`
   - Confirm Password: `Test@123`
5. Click "Register"

#### Expected Results:
- ✅ Success message appears
- ✅ Navigated to home screen
- ✅ WebSocket connection established
- ✅ Map loads with current location

#### Backend Verification:
```bash
# Check backend logs
# Should see:
# POST /api/auth/register - 201
# JWT token generated
```

#### Troubleshooting:
- **Error: "Email already exists"** → Use different email
- **Error: "Network error"** → Check backend is running on port 3000
- **Password validation fails** → Ensure password meets requirements

---

### Scenario 2: Driver Registration & Dashboard Access

#### Steps:
1. Logout from user account
2. Return to role selection
3. Select "Driver" role
4. Register as driver:
   - Username: `driver1`
   - Email: `driver1@example.com`
   - Password: `Driver@123`
   - Role: Select "Driver" from dropdown
5. Click "Register"

#### Expected Results:
- ✅ Success message appears
- ✅ Navigated to Driver Dashboard
- ✅ Welcome card shows driver name
- ✅ Bus selection card visible

#### Backend Verification:
```bash
# Check user created with role='driver'
# POST /api/auth/register - 201
```

---

### Scenario 3: Real-Time Location Tracking (Core Feature)

This is the **critical test** for the real-time tracking system.

#### Part A: Driver Starts Trip

1. **In Driver App:**
   - Enter bus number: `KA-57-F-1001`
   - Click "Search" icon
   - Verify bus is found and selected
   - Click "Start Trip"

2. **Expected Results:**
   - ✅ Trip status changes to "ACTIVE"
   - ✅ Green "ACTIVE" badge appears
   - ✅ Trip controls are enabled
   - ✅ Location streaming starts (LIVE indicator shows)
   - ✅ Trip start time begins counting

3. **Backend Console:**
```
WebSocket: Driver joined room: driver-<id>
Location update received: { busId: 1, lat: 12.xxxx, lng: 77.xxxx }
Broadcasting to bus-1 room
```

#### Part B: User Tracks Bus

1. **Open User App (different device/emulator):**
   - Login as user (`testuser1`)
   - Navigate to Home screen
   - Search for bus: `KA-57-F-1001`
   - Tap "Track on Map"

2. **Expected Results:**
   - ✅ Bus map screen opens
   - ✅ Bus marker appears on map
   - ✅ Marker color: Red (EXPRESS) or Blue (NORMAL)
   - ✅ Info window shows bus number and status

3. **Backend Console:**
```
WebSocket: User joined room: bus-1
Tracking bus: 1
```

#### Part C: Verify Real-Time Updates

1. **In Driver App:**
   - Update bus status to "DELAYED"
   - Change crowd level to 60%
   - Enter next stop: "MG Road"
   - Wait 10 seconds for location update

2. **In User App (automatically):**
   - ✅ Bus marker position updates
   - ✅ Info window refreshes with new status
   - ✅ "DELAYED" emoji appears
   - ✅ Next stop shows "MG Road"

3. **Backend Console:**
```
Location update: { status: 'DELAYED', crowdLevel: 60, nextStop: 'MG Road' }
Event emitted: busLocationUpdate
Clients in room: 2
```

#### Part D: Multiple Concurrent Users

1. **Open 2-3 User Apps:**
   - All tracking the same bus
   - Verify all receive updates simultaneously

2. **Expected Results:**
   - ✅ All users see marker move in sync
   - ✅ All users see status updates
   - ✅ No lag or delay between clients

#### Part E: Driver Ends Trip

1. **In Driver App:**
   - Click "End Trip" button
   - Confirm action

2. **Expected Results:**
   - ✅ Trip status changes to inactive
   - ✅ Location streaming stops (LIVE indicator disappears)
   - ✅ Trip statistics preserved
   - ✅ "Start Trip" button becomes available again

3. **In User Apps:**
   - ✅ Bus remains visible but stops updating
   - ✅ Status shows last known position

---

### Scenario 4: Route Tracking with Polylines

#### Steps:
1. **In User App:**
   - Go to Home → "Track Live Route"
   - Select a route from list (e.g., "R001 - Bangalore - Mysore")
   - Tap "Track on Map"

2. **Expected Results:**
   - ✅ Map opens with route polyline (blue dashed line)
   - ✅ Orange markers at each stop
   - ✅ Camera auto-fits to show entire route
   - ✅ All active buses on route visible

3. **With Google API Key:**
   - ✅ Polyline follows actual roads
   - ✅ Smooth curves and turns

4. **Without API Key (Fallback):**
   - ✅ Straight lines between stops
   - ✅ Still functional and clear

---

### Scenario 5: Pass Purchase Flow

#### Steps:
1. **In User App:**
   - Go to "My Tickets/Pass"
   - Click "Buy New Pass"
   - Select pass type: MONTHLY
   - Select route from dropdown
   - Choose origin and destination stops
   - Select payment method: UPI
   - Review calculated fare
   - Click "Purchase"

2. **Expected Results:**
   - ✅ Loading spinner during purchase
   - ✅ Success message appears
   - ✅ Navigated back to pass list
   - ✅ New pass appears in "Active Passes" tab
   - ✅ Pass details correct (dates, fare, route)

3. **Backend Verification:**
```bash
# POST /api/passes - 201
# Pass created in database
# Transaction ID logged
```

---

### Scenario 6: Feedback Submission

#### Steps:
1. **In User App:**
   - Go to "Feedback"
   - Click "Submit New Feedback"
   - Select category: "Bus Condition"
   - Rate: 4 stars
   - Add comment: "Clean and comfortable ride"
   - Click "Submit Feedback"

2. **Expected Results:**
   - ✅ Loading during submission
   - ✅ Success message
   - ✅ Feedback appears in "My Feedback" list
   - ✅ Date and status visible

3. **Backend Verification:**
```bash
# POST /api/feedback - 201
# Feedback stored with user_id
```

---

## WebSocket Testing

### Manual WebSocket Test (Advanced)

Use a WebSocket client like **Postman** or **wscat**:

```bash
# Install wscat
npm install -g wscat

# Connect to WebSocket server
wscat -c ws://localhost:3000

# After connection, send:
{
  "event": "driverJoin",
  "driverId": 1
}

# Send location update:
{
  "event": "locationUpdate",
  "data": {
    "busId": 1,
    "lat": 12.9716,
    "lng": 77.5946,
    "status": "ON_TIME",
    "crowdLevel": 50,
    "nextStop": "Test Stop"
  }
}

# You should receive broadcast:
{
  "event": "busLocationUpdate",
  "data": { ... }
}
```

---

## API Endpoint Testing

### Using cURL or Postman

#### 1. Register User
```bash
curl -X POST http://localhost:3000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "apitest",
    "email": "apitest@example.com",
    "password": "Test@123",
    "fullName": "API Test User",
    "phone": "9876543210"
  }'
```

#### 2. Login
```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "apitest@example.com",
    "password": "Test@123"
  }'
```

**Save the token from response!**

#### 3. Get Buses (Authenticated)
```bash
curl http://localhost:3000/api/buses \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

#### 4. Get Routes
```bash
curl http://localhost:3000/api/routes \
  -H "Authorization: Bearer YOUR_TOKEN_HERE"
```

#### 5. Update Bus Location (Driver)
```bash
curl -X PUT http://localhost:3000/api/buses/1/location \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer DRIVER_TOKEN" \
  -d '{
    "latitude": 12.9716,
    "longitude": 77.5946,
    "status": "ON_TIME",
    "crowdLevel": 50,
    "nextStop": "Test Stop"
  }'
```

---

## Performance Testing

### Load Testing Scenario

1. **Simulate 10 concurrent drivers:**
   - All streaming location every 10 seconds
   - Different bus IDs

2. **Simulate 50 concurrent users:**
   - All tracking various buses
   - Receiving real-time updates

3. **Monitor:**
   - Server CPU usage
   - Memory consumption
   - WebSocket connection count
   - Response times

4. **Expected:**
   - < 100ms location update latency
   - < 5% CPU usage for 60 connections
   - No memory leaks
   - All clients receive updates

---

## Common Issues & Solutions

### Issue 1: WebSocket Not Connecting
**Symptoms:** "WebSocket connection failed" in console

**Solutions:**
1. Check backend is running: `http://localhost:3000/api/health`
2. Verify CORS settings in backend `.env`
3. Check firewall isn't blocking port 3000
4. Ensure Android/iOS allows local network connections

### Issue 2: Bus Location Not Updating
**Symptoms:** Driver sends updates but user doesn't see changes

**Solutions:**
1. Check WebSocket connection on both devices
2. Verify driver selected correct bus ID
3. Check backend logs for "busLocationUpdate" events
4. Ensure user is tracking the correct bus number
5. Verify `busProvider.startListeningToWebSocket()` called

### Issue 3: Authentication Fails
**Symptoms:** "Unauthorized" or "Token invalid"

**Solutions:**
1. Check JWT_SECRET matches in backend `.env`
2. Verify token saved in SharedPreferences
3. Check token expiry (default 7 days)
4. Try re-login to get fresh token

### Issue 4: GPS Location Unavailable
**Symptoms:** "Location Unavailable" error

**Solutions:**
1. Enable location permissions in device settings
2. Turn on GPS/Location services
3. In Android Studio: Send mock location via emulator controls
4. Check `LocationProvider.getCurrentLocation()` implementation

### Issue 5: Database Connection Failed
**Symptoms:** "Access denied for user 'root'@'localhost'"

**Solutions:**
1. Update `DB_PASSWORD` in `.env` to your MySQL password
2. Create database: `CREATE DATABASE ksrtc_smart_transport;`
3. Check MySQL is running: `mysql --version`
4. Test connection: `mysql -u root -p`

---

## Success Criteria

### ✅ System is Working If:

1. **Authentication:**
   - Users can register and login
   - JWT tokens issued and validated
   - Role-based access working

2. **Real-Time Tracking:**
   - Driver location updates every 10 seconds
   - User receives updates within 1 second
   - Multiple users can track same bus
   - WebSocket connections stable

3. **Map Display:**
   - Buses appear as markers
   - Markers update position smoothly
   - Info windows show correct data
   - Route polylines display correctly

4. **Data Flow:**
   - Driver → Backend → All Users
   - No data loss
   - No duplicate updates
   - Proper error handling

5. **User Experience:**
   - Loading states show during operations
   - Errors display with retry options
   - Success messages confirm actions
   - App doesn't crash under load

---

## Testing Checklist

### Pre-Testing
- [ ] Backend server running
- [ ] Database created and accessible
- [ ] Flutter dependencies installed
- [ ] Test devices/emulators ready
- [ ] Network connectivity confirmed

### Core Features
- [ ] User registration works
- [ ] Driver registration works
- [ ] Login/logout functional
- [ ] JWT authentication working
- [ ] WebSocket connection established

### Real-Time Tracking
- [ ] Driver can start trip
- [ ] Location updates send every 10s
- [ ] User can track bus
- [ ] Markers update in real-time
- [ ] Multiple users receive updates
- [ ] Driver can end trip
- [ ] Status updates reflect immediately

### Additional Features
- [ ] Route polylines display
- [ ] Stop markers show correctly
- [ ] Pass purchase completes
- [ ] Feedback submission works
- [ ] Journey planner searches routes
- [ ] Nearby stops load with location

### Error Handling
- [ ] Network errors show retry
- [ ] Invalid credentials rejected
- [ ] Location permission denied handled
- [ ] Empty states display correctly
- [ ] Loading indicators appear

### Performance
- [ ] App loads within 3 seconds
- [ ] Location updates < 1s latency
- [ ] No UI lag during updates
- [ ] Memory usage stable
- [ ] Battery consumption reasonable

---

## Next Steps After Testing

1. **Document Issues Found**
   - Create issue log with screenshots
   - Priority: Critical, High, Medium, Low
   - Assign to appropriate modules

2. **Performance Optimization**
   - Profile app for bottlenecks
   - Optimize WebSocket payload size
   - Add caching where appropriate
   - Reduce unnecessary API calls

3. **Production Preparation**
   - Change JWT_SECRET to secure value
   - Update CORS to production domains
   - Enable SSL/TLS for API
   - Set up production database
   - Configure environment variables

4. **User Acceptance Testing**
   - Test with real drivers
   - Collect feedback from users
   - Monitor crash reports
   - Track performance metrics

---

## Support & Debugging

### Enable Debug Logs

**Flutter:**
```dart
// In main.dart or specific provider
debugPrint('WebSocket message: $data');
```

**Backend:**
```javascript
// In server.js
console.log('[DEBUG]', message);
```

### View Real-Time Logs

**Backend:**
```bash
cd backend
npm start
# Logs appear in terminal
```

**Flutter:**
```bash
flutter logs
# Or in IDE: View → Tool Windows → Flutter
```

### Database Queries

```sql
-- Check registered users
SELECT id, username, email, role FROM users;

-- Check active trips
SELECT * FROM trips WHERE end_time IS NULL;

-- Check recent location updates
SELECT * FROM bus_locations ORDER BY updated_at DESC LIMIT 10;

-- Check passes
SELECT * FROM passes WHERE is_active = 1;
```

---

## Conclusion

This testing guide covers all critical paths through the KSRTC Smart Transportation System. Follow these scenarios systematically to ensure the application is production-ready. Document all findings and iterate until all success criteria are met.

**Happy Testing! 🚀**
