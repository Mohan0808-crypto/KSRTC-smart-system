# Backend Integration Complete ✅

## What Was Built

### Backend API Server (Node.js/Express)
Created a complete REST API with WebSocket support in the `backend/` directory:

**Structure:**
```
backend/
├── config/
│   └── database.js          # MySQL connection pool
├── middleware/
│   └── auth.js              # JWT authentication middleware
├── routes/
│   ├── auth.js              # Register, login, verify token
│   ├── buses.js             # Bus CRUD, location updates
│   ├── routes.js            # Routes and stops
│   ├── schedules.js         # Schedule management
│   ├── feedback.js          # Feedback system
│   └── passes.js            # Pass management
├── server.js                # Main server with Socket.IO
├── package.json             # Dependencies
└── .env                     # Configuration
```

**Features:**
- ✅ JWT-based authentication for all roles (USER, DEPOT, DRIVER, SUPER_ADMIN)
- ✅ RESTful API endpoints for buses, routes, schedules, feedback, passes
- ✅ WebSocket (Socket.IO) for real-time bus location streaming
- ✅ Role-based access control
- ✅ MySQL database integration
- ✅ CORS and security middleware

**Server Status:**
- Running on `http://localhost:3000`
- API endpoints: `http://localhost:3000/api/*`
- WebSocket ready for real-time updates
- Health check: `http://localhost:3000/api/health`

### Flutter Integration

**New Services:**
1. **ApiService** ([lib/services/api_service.dart](lib/services/api_service.dart))
   - HTTP client wrapper with token management
   - Methods for all backend endpoints
   - Automatic auth header injection
   - Response parsing and error handling

2. **WebSocketService** ([lib/services/websocket_service.dart](lib/services/websocket_service.dart))
   - Socket.IO client wrapper
   - Real-time bus location tracking
   - Event emitters and listeners
   - Connection management

**Updated Providers:**
- **AuthProvider** ([lib/providers/auth_provider.dart](lib/providers/auth_provider.dart))
  - Integrated with ApiService for real authentication
  - Token storage via SharedPreferences
  - WebSocket connection on login
  - Session verification and restoration

## How to Use

### 1. Start Backend Server

```powershell
# From project root
cd backend

# Install dependencies (already done)
npm install

# Configure database in .env
# Update DB_PASSWORD if MySQL has a password

# Start server
npm start

# For development with auto-reload
npm run dev
```

**Expected Output:**
```
🚀 KSRTC Backend Server running on port 3000
📡 WebSocket server ready
🔗 API URL: http://localhost:3000/api
🏥 Health check: http://localhost:3000/api/health
```

### 2. Configure MySQL (If Needed)

If you see database connection errors:

```powershell
# Edit backend/.env
DB_PASSWORD=your_mysql_password

# Or create user without password:
mysql -u root -p
CREATE USER 'root'@'localhost' IDENTIFIED BY '';
GRANT ALL PRIVILEGES ON ksrtc_smart_transport.* TO 'root'@'localhost';
FLUSH PRIVILEGES;
```

### 3. Run Flutter App

```powershell
# From project root
flutter run
```

Now the app will:
- Authenticate against the real backend
- Store JWT tokens
- Connect to WebSocket for real-time updates
- Make API calls instead of using dummy data

## API Endpoints Reference

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login (all roles)
- `GET /api/auth/verify` - Verify token

### Buses
- `GET /api/buses` - Get all buses (filters: status, routeId, depotId)
- `GET /api/buses/:id` - Get bus by ID
- `GET /api/buses/route/:routeId` - Get buses on route
- `PUT /api/buses/:id/location` - Update location (Driver)
- `PUT /api/buses/:id/status` - Update status (Admin)

### Routes
- `GET /api/routes` - Get all routes
- `GET /api/routes/:id/stops` - Get route stops
- `GET /api/routes/nearby/:lat/:lng` - Get nearby stops

### Schedules
- `GET /api/schedules` - Get schedules
- `POST /api/schedules` - Create (Admin)
- `PUT /api/schedules/:id` - Update (Admin)
- `DELETE /api/schedules/:id` - Delete (Admin)

### Feedback
- `GET /api/feedback/my` - Get user feedback
- `POST /api/feedback` - Submit feedback
- `PUT /api/feedback/:id/respond` - Admin response

### Passes
- `GET /api/passes/my` - Get user passes
- `POST /api/passes` - Purchase pass
- `GET /api/passes/validate/:id` - Validate pass

## WebSocket Events

### Client → Server
- `driverJoin(busId)` - Driver joins bus room
- `trackBus(busId)` - User tracks bus
- `trackRoute(routeId)` - User tracks route
- `locationUpdate({ busId, lat, lng, status, crowdLevel, nextStop })` - Driver sends location
- `stopTracking(id)` - Stop tracking

### Server → Client
- `busLocationUpdate({ busId, lat, lng, status, crowdLevel, nextStop, timestamp })` - Real-time location update

## Testing the Backend

### 1. Health Check
```powershell
curl http://localhost:3000/api/health
```

### 2. Register a User
```powershell
curl -X POST http://localhost:3000/api/auth/register `
  -H "Content-Type: application/json" `
  -d '{"username":"testuser","email":"test@example.com","phone":"9876543210","password":"password123"}'
```

### 3. Login
```powershell
curl -X POST http://localhost:3000/api/auth/login `
  -H "Content-Type: application/json" `
  -d '{"username":"testuser","password":"password123","role":"USER"}'
```

Save the token from response.

### 4. Get Buses (Authenticated)
```powershell
$token = "your_jwt_token_here"
curl http://localhost:3000/api/buses `
  -H "Authorization: Bearer $token"
```

## Next Steps

### Immediate
1. **Test Authentication Flow**
   - Try registering and logging in via Flutter app
   - Verify token is stored
   - Check WebSocket connection

2. **Update Remaining Providers**
   - BusProvider: Use ApiService.getBuses() instead of dummy data
   - Load real buses from backend
   - Subscribe to WebSocket for real-time updates

3. **Driver Location Streaming**
   - Implement location updates in Driver dashboard
   - Use WebSocketService.sendLocationUpdate()
   - Test real-time tracking on user side

### Short Term
4. **Feedback Integration**
   - Connect FeedbackScreen to ApiService.submitFeedback()
   - Load user feedback history from API
   - Display admin responses

5. **Pass Management**
   - Integrate PassManagementScreen with ApiService.getMyPasses()
   - Implement pass purchase flow
   - Add payment gateway (Razorpay/PayU)

6. **Schedule Management**
   - Connect depot admin screens to schedule APIs
   - Implement CRUD operations
   - Dynamic schedule updates

### Medium Term
7. **Real-Time Map Updates**
   - Update BusMapScreen to listen for WebSocket events
   - Animate bus markers on location updates
   - Show route polylines

8. **Push Notifications**
   - Implement notification triggers on backend
   - Add FCM integration
   - Notify users of delays, arrivals, etc.

## Troubleshooting

### Backend won't start
- Check if port 3000 is already in use
- Verify Node.js version >= 16
- Check `.env` file exists and has correct values

### Database connection failed
- Verify MySQL is running
- Check credentials in `.env`
- Ensure database `ksrtc_smart_transport` exists
- Run `database/schema.sql` if tables missing

### Flutter app can't connect
- Ensure backend is running on http://localhost:3000
- Check `lib/utils/constants.dart` has correct baseUrl
- For physical device testing, use your computer's IP instead of localhost
- Disable HTTPS requirement in `AndroidManifest.xml` for local testing

### WebSocket not connecting
- Backend must be running
- Check Socket.IO client version compatibility
- Verify no firewall blocking WebSocket connections

## Files Modified/Created

### Backend (New)
- `backend/package.json` - Dependencies
- `backend/server.js` - Main server
- `backend/.env` - Configuration
- `backend/config/database.js` - MySQL pool
- `backend/middleware/auth.js` - JWT middleware
- `backend/routes/*.js` - 6 route files

### Flutter (Modified)
- `lib/services/api_service.dart` - NEW: HTTP client
- `lib/services/websocket_service.dart` - NEW: WebSocket client
- `lib/providers/auth_provider.dart` - Updated to use API

### Documentation
- `backend/README.md` - Backend documentation
- `BACKEND_INTEGRATION.md` - This file

---

**Status**: ✅ Backend fully functional and ready for Flutter integration
**Next Action**: Test authentication flow and update BusProvider to load real data
