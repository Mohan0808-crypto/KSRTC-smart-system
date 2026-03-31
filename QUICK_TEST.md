# Quick Start Testing Script

## Prerequisites Check
- [ ] MySQL running on port 3306
- [ ] Node.js installed (v14+)
- [ ] Flutter SDK installed
- [ ] Android Studio / VS Code with Flutter

## Step 1: Setup Database
```bash
# Connect to MySQL
mysql -u root -p

# Run the schema
source backend/schema.sql

# Or manually:
mysql -u root -p < backend/schema.sql
```

## Step 2: Start Backend Server
```bash
cd backend
npm install
npm start
```

**Expected Output:**
```
🚀 KSRTC Backend Server running on port 3000
📡 WebSocket server ready
```

**Test Backend Health:**
```bash
curl http://localhost:3000/api/health
# Should return: {"status":"ok","timestamp":"..."}
```

## Step 3: Run Flutter App
```bash
# In project root
flutter pub get
flutter run

# Or in Android Studio: Click Run button
```

## Step 4: Quick Test Flow

### Test 1: Register User (30 seconds)
1. Select "User" role
2. Click "Register"
3. Fill form:
   - Username: `quicktest`
   - Email: `quicktest@test.com`
   - Password: `Test@123`
4. Submit
5. ✅ Should see home screen

### Test 2: Register Driver (30 seconds)
1. Logout
2. Select "Driver" role
3. Register:
   - Username: `driver_test`
   - Email: `driver@test.com`
   - Password: `Test@123`
4. ✅ Should see Driver Dashboard

### Test 3: Real-Time Tracking (2 minutes)
1. **Driver App:**
   - Enter bus: `KA-57-F-1001`
   - Search & select
   - Click "Start Trip"
   - ✅ See LIVE indicator

2. **User App (different device/emulator):**
   - Search bus: `KA-57-F-1001`
   - Track on map
   - ✅ See bus marker

3. **Wait 10 seconds:**
   - ✅ User sees marker update

4. **Driver changes status:**
   - Set to "DELAYED"
   - ✅ User sees status change

### Test 4: Verify Backend Logs
Check terminal for:
```
Location update received: { busId: 1, lat: ..., lng: ... }
Broadcasting to bus-1 room
Event emitted: busLocationUpdate
Clients in room: 2
```

## Success Checklist
- [ ] Backend starts without errors
- [ ] Database connects successfully
- [ ] User registration works
- [ ] Driver registration works
- [ ] Login/logout functional
- [ ] WebSocket connects
- [ ] Location updates stream every 10s
- [ ] Map markers update in real-time
- [ ] Status changes reflect immediately

## Troubleshooting

### Database Connection Failed
```bash
# Check MySQL is running
mysql --version
mysql -u root -p

# Update backend/.env with correct password
DB_PASSWORD=your_mysql_password
```

### WebSocket Not Working
```bash
# Check CORS settings in backend/.env
ALLOWED_ORIGINS=http://localhost:*,http://127.0.0.1:*

# Restart backend after changes
```

### Location Not Updating
```bash
# In Android Studio: 
# Extended Controls → Location → Send GPS coordinates

# Check Flutter console for errors
flutter logs
```

## Full Testing
For comprehensive testing, see [TESTING_GUIDE.md](./TESTING_GUIDE.md)

## API Test (Optional)
```bash
# Register via API
curl -X POST http://localhost:3000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "username": "apitest",
    "email": "api@test.com",
    "password": "Test@123",
    "fullName": "API Test"
  }'

# Login
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "api@test.com",
    "password": "Test@123"
  }'

# Get buses (use token from login response)
curl http://localhost:3000/api/buses \
  -H "Authorization: Bearer YOUR_TOKEN"
```

## Next Steps
1. Complete [TESTING_GUIDE.md](./TESTING_GUIDE.md) scenarios
2. Test with multiple devices
3. Monitor performance under load
4. Document any issues found
5. Prepare for production deployment
