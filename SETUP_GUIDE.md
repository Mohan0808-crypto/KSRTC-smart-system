# KSRTC Smart Transportation System - Setup Guide

## 📋 Quick Start Guide

### Step 1: Install Dependencies

```powershell
# Navigate to project directory
cd d:\SRP

# Get Flutter packages
flutter pub get
```

### Step 2: Setup MySQL Database

1. **Install MySQL** (if not already installed):
   - Download from: https://dev.mysql.com/downloads/installer/
   - Install MySQL Server and Workbench

2. **Create Database**:
```sql
CREATE DATABASE ksrtc_smart_transport;
USE ksrtc_smart_transport;
```

3. **Run Schema**:
```sql
SOURCE d:/SRP/database/schema.sql;
SOURCE d:/SRP/database/sample_data.sql;
```

### Step 3: Configure Google Maps API

1. Get API Key from: https://console.cloud.google.com/
2. Enable these APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Directions API
   - Places API

3. Update `android/app/src/main/AndroidManifest.xml`:
```xml
<application>
    <meta-data
        android:name="com.google.android.geo.API_KEY"
        android:value="YOUR_API_KEY_HERE"/>
</application>
```

### Step 4: Configure Android Permissions

File already configured in AndroidManifest.xml with:
- INTERNET permission
- ACCESS_FINE_LOCATION permission
- ACCESS_COARSE_LOCATION permission

### Step 5: Run the Application

```powershell
# Check connected devices
flutter devices

# Run on connected device/emulator
flutter run

# For release build
flutter build apk --release
```

## 🎨 Application Features Status

### ✅ Completed Features
- Multi-role authentication system (User, Depot, Driver, Super Admin)
- Role selection screen
- Login/Register screens
- User home screen with KSRTC theme
- Track bus by number functionality
- Time table screen layout
- Journey planner screen layout
- MySQL database schema with all tables
- Sample data for 10 depots
- Routes for Bangalore, Mysore, Kolar, etc.
- State management with Provider
- Location services integration

### 🚧 In Progress Features
- Google Maps integration with markers
- Real-time bus tracking
- ETA calculations
- Nearby stops with distance
- Fare calculator logic
- Pass purchase system

### 📝 Pending Features
- Backend API server (Node.js/Express)
- WebSocket for real-time updates
- Driver app complete functionality
- Depot admin panel
- Super admin dashboard
- Push notifications
- Payment gateway integration

## 🗂️ Project Structure Overview

```
d:\SRP\
├── lib\
│   ├── main.dart                   # App entry point
│   ├── models\                     # Data models
│   ├── providers\                  # State management
│   ├── screens\                    # All UI screens
│   │   ├── auth\                   # Authentication screens
│   │   ├── user\                   # User-facing screens
│   │   ├── depot\                  # Depot admin screens
│   │   ├── driver\                 # Driver screens
│   │   └── superadmin\             # Super admin screens
│   ├── utils\                      # Constants & utilities
│   └── widgets\                    # Reusable widgets
├── database\
│   ├── schema.sql                  # Database structure
│   └── sample_data.sql             # Dummy data
├── assets\                         # Images, icons, fonts
├── android\                        # Android configuration
├── ios\                            # iOS configuration
├── pubspec.yaml                    # Dependencies
└── README.md                       # Documentation
```

## 🔑 Default Login Credentials

### Super Admin
- Username: `superadmin`
- Password: `admin123`

### Depot Admin (Example)
- Username: `bangalore_admin` (create via Super Admin)
- Password: Set during creation
- Location: `Bangalore`

### User
- Register new user from app
- Or login with any username/password (dummy authentication currently)

### Driver
- Assigned by Depot Admin
- Login with driver credentials

## 🚌 Sample Routes and Schedules

### Bangalore Routes
1. **Bangalore - Kollegal**: Every 10 minutes (Non-Express)
2. **Bangalore - Hosur**: Every 10 mins (Non-Express), Every 30 mins (Express)
3. **Bangalore - Kudlu Gate**: Every 1 hour
4. **Bangalore - Kanakapura**: Every 10 minutes (Mixed)
5. **Bangalore - MM Hills**: Special schedule (Mon/Sat/Sun)
6. **Bangalore - Belgaum**: Every 20 minutes (Express only)
7. **Bangalore - Tirupati**: Every 20 minutes (Express only)
8. **Bangalore - Kolar**: Mixed timings

### Mysore Routes
1. **Mysore - Tumkuru**: Every 20 mins (Non-Express), Every 30 mins (Express)
2. **Mysore - Kollegal**: Every 4-10 minutes

### Kollegal Routes
1. **Kollegal - Bangalore**: Every 10 minutes
2. **Kollegal - Mysore**: Every 4-10 minutes (Non-Express), Every 25-35 mins (Express)

## 🎯 Bus Timings

- **First Bus**: 04:00 AM (all routes)
- **Last Bus**: 
  - Most routes: 22:00 (10:00 PM)
  - Some routes: 23:00 (11:00 PM)
- **Frequency**: Varies by route (5-60 minutes)

## 📊 Database Tables

1. **users** - User accounts and authentication
2. **depots** - Depot information and locations
3. **routes** - Bus routes with origin/destination
4. **route_stops** - Stops along each route
5. **drivers** - Driver details and assignments
6. **buses** - Bus information and real-time status
7. **schedules** - Time schedules for routes
8. **passes** - User passes (daily/weekly/monthly)
9. **feedback** - User feedback and ratings
10. **notifications** - System notifications

## 🔧 Troubleshooting

### Flutter Issues
```powershell
# Clean build
flutter clean

# Get packages
flutter pub get

# Rebuild
flutter run
```

### MySQL Connection Issues
- Check MySQL service is running
- Verify credentials in constants.dart
- Ensure port 3306 is not blocked

### Google Maps Not Showing
- Verify API key is correct
- Check if Maps SDK is enabled
- Ensure internet permission is granted

### Location Not Working
- Enable location services on device
- Grant location permissions in app settings
- Check GPS is turned on

## 📱 Testing

### Test Scenarios

1. **User Registration**
   - Open app → Select User → Register
   - Fill all details → Submit
   - Should navigate to home screen

2. **Track Bus**
   - Home → Track Bus icon
   - Enter: KA57F1001
   - Should show bus details

3. **Journey Planner**
   - Home → Journey Planner
   - Enter origin and destination
   - Should show available routes

4. **Depot Admin Login**
   - Select Depot Admin role
   - Enter credentials with location
   - Should navigate to depot dashboard

## 🚀 Next Development Steps

1. **Implement Backend API** (Priority: High)
   - Create Node.js/Express server
   - Connect to MySQL database
   - Implement RESTful endpoints
   - Add Socket.IO for real-time updates

2. **Complete Google Maps Integration** (Priority: High)
   - Add bus markers on map
   - Show real-time bus movement
   - Display route polylines
   - Calculate ETA

3. **Fare Calculator Logic** (Priority: Medium)
   - Distance-based calculation
   - Pass pricing
   - Peak/non-peak rates

4. **Payment Integration** (Priority: Medium)
   - Razorpay/Paytm integration
   - Pass purchase flow
   - Transaction history

5. **Notifications** (Priority: Medium)
   - Bus arrival alerts
   - Delay notifications
   - Schedule changes

6. **Driver App Features** (Priority: High)
   - Trip management
   - Real-time location sharing
   - Route navigation

7. **Admin Dashboards** (Priority: High)
   - Depot admin panel
   - Super admin panel
   - Analytics and reports

## 📞 Support

For technical support or questions:
- Create an issue in the repository
- Contact development team
- Check documentation in README.md

## 📄 License

MIT License - See LICENSE file for details

---

**Last Updated**: December 26, 2025  
**Version**: 1.0.0  
**Status**: Active Development
