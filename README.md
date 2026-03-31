# KSRTC Smart Transportation System

A comprehensive Flutter-based smart transportation system for Karnataka State Road Transport Corporation (KSRTC) with real-time bus tracking, journey planning, and multi-role management.

## Features

### 🎯 Multi-Role System
- **User**: Track buses, plan journeys, buy passes, provide feedback
- **Depot Admin**: Manage buses, drivers, routes, and schedules
- **Driver**: Real-time location updates, trip management
- **Super Admin**: System-wide control, depot management, analytics

### 🚌 User Features
- **Track Bus by Number**: Real-time bus location and ETA
- **Time Table**: View bus schedules by route or stop
- **Journey Planner**: Find routes between origin and destination
- **Live Route Tracking**: See buses moving on map in real-time
- **Nearby Stops**: Find all depot stops near your location
- **Fare Calculator**: Calculate fares for different routes
- **Pass Management**: Buy and manage daily/weekly/monthly passes
- **Pollution Savings**: Calculate CO2 saved by using KSRTC
- **Feedback System**: Rate and review bus services
- **Contact Us**: Reach depot admins and support

### 🏢 Depot Admin Features
- Location-based login
- Manage buses and assign drivers
- Create and update schedules
- Monitor real-time bus locations
- Receive and respond to feedback
- Generate reports

### 🚗 Driver Features
- Start/End trip management
- Real-time location sharing
- Route navigation
- Passenger count updates
- Trip history

### 👨‍💼 Super Admin Features
- Manage all depots
- Create depot admins
- Add new routes and locations
- System-wide analytics
- Feedback management

## Project Structure

```
lib/
├── main.dart
├── models/
│   ├── user_model.dart
│   ├── bus_model.dart
│   ├── route_model.dart
│   ├── schedule_model.dart
│   ├── depot_model.dart
│   ├── driver_model.dart
│   ├── feedback_model.dart
│   └── pass_model.dart
├── providers/
│   ├── auth_provider.dart
│   ├── bus_provider.dart
│   └── location_provider.dart
├── screens/
│   ├── auth/
│   │   ├── role_selection_screen.dart
│   │   ├── login_screen.dart
│   │   └── register_screen.dart
│   ├── user/
│   │   ├── home_screen.dart
│   │   ├── track_bus_screen.dart
│   │   ├── time_table_screen.dart
│   │   ├── journey_planner_screen.dart
│   │   ├── nearby_stops_screen.dart
│   │   ├── fare_calculator_screen.dart
│   │   ├── pass_management_screen.dart
│   │   ├── feedback_screen.dart
│   │   └── contact_us_screen.dart
│   ├── depot/
│   │   ├── depot_dashboard.dart
│   │   ├── manage_buses_screen.dart
│   │   ├── manage_drivers_screen.dart
│   │   └── depot_feedback_screen.dart
│   ├── driver/
│   │   ├── driver_dashboard.dart
│   │   ├── trip_screen.dart
│   │   └── navigation_screen.dart
│   └── superadmin/
│       ├── super_admin_dashboard.dart
│       ├── manage_depots_screen.dart
│       ├── manage_routes_screen.dart
│       └── system_analytics_screen.dart
├── utils/
│   ├── app_colors.dart
│   └── constants.dart
└── widgets/
    ├── bus_card.dart
    ├── route_card.dart
    └── custom_map.dart
```

## Database Schema

### Tables
- **users**: User authentication and profiles
- **depots**: Depot locations and details
- **routes**: Bus routes with origin/destination
- **route_stops**: Stops along each route
- **drivers**: Driver information and assignments
- **buses**: Bus details and real-time status
- **schedules**: Time schedules for routes
- **passes**: User passes (daily/weekly/monthly)
- **feedback**: User feedback and ratings
- **notifications**: System notifications

## Setup Instructions

### 1. Prerequisites
- Flutter SDK (>=3.0.0)
- MySQL Server
- VS Code or Android Studio
- Android/iOS Emulator or Physical Device

### 2. Install Dependencies
```powershell
flutter pub get
```

### 3. Setup MySQL Database
```powershell
# Login to MySQL
mysql -u root -p

# Create database
CREATE DATABASE ksrtc_smart_transport;

# Use database
USE ksrtc_smart_transport;

# Run schema file
source database/schema.sql;

# Run sample data file
source database/sample_data.sql;
```

### 4. Configure API Keys
Create a `.env` file in the root directory:
```
GOOGLE_MAPS_API_KEY=your_google_maps_api_key
DB_HOST=localhost
DB_PORT=3306
DB_NAME=ksrtc_smart_transport
DB_USER=root
DB_PASSWORD=your_password
```

### 5. Update Android Manifest
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<manifest>
    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
    
    <application>
        <meta-data
            android:name="com.google.android.geo.API_KEY"
            android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
    </application>
</manifest>
```

### 6. Run the App
```powershell
flutter run
```

## Routes and Timings

### Bangalore Routes
- **Bangalore - Kollegal**: Every 10 mins (Non-Express)
- **Bangalore - Hosur**: Every 10 mins (Non-Express), Every 30 mins (Express)
- **Bangalore - Kudlu Gate**: Every 1 hour (Non-Express)
- **Bangalore - Kanakapura**: Every 10 mins (Both)
- **Bangalore - MM Hills**: Mixed timings, Express on Mon/Sat/Sun
- **Bangalore - Belgaum**: Every 20 mins (Express only)
- **Bangalore - Tirupati**: Every 20 mins (Express only)

### Mysore Routes
- **Mysore - Tumkuru**: Every 20 mins (Non-Express), Every 30 mins (Express)
- **Mysore - Kollegal**: Every 4-10 mins (Non-Express), Every 25-35 mins (Express)

### Other Routes
- All routes operate from 04:00 AM
- Last buses vary by route (21:00 - 23:00)
- Festival schedules can be configured

## Features Implementation Status

✅ Role-based authentication
✅ Database schema with sample data
✅ User registration and login
✅ State management with Provider
✅ Location services
✅ Color theme matching KSRTC brand
⏳ User home screen (in progress)
⏳ Bus tracking functionality
⏳ Google Maps integration
⏳ Journey planner
⏳ Fare calculator
⏳ Pass management
⏳ Depot admin dashboard
⏳ Driver app features
⏳ Super admin panel

## Design Guidelines

### Color Scheme
- **Primary**: #B94174 (KSRTC Pink/Maroon)
- **Secondary**: #8B1E5B
- **Accent**: #FFA726 (Orange)
- **Success**: #4CAF50
- **Warning**: #FF9800
- **Error**: #E53E52

### UI Components
- Rounded corners (12-16px)
- Card-based design
- Material Design principles
- Gradient backgrounds for headers
- Icon-based navigation

## Bus Status Indicators
- ✓ On Time
- ⚡ Fast (ahead of schedule)
- 🐌 Delayed
- 🚦 Traffic

## Crowd Levels
- **Low**: < 30% capacity
- **Moderate**: 30-70% capacity
- **High**: > 70% capacity

## Next Steps

1. **Complete User Interface Screens** (Next task)
   - Home screen with all features
   - Track bus screen with map
   - Time table with search
   - Journey planner
   - Fare calculator
   - Pass management

2. **Implement Real-time Tracking**
   - Google Maps integration
   - WebSocket for live updates
   - ETA calculations
   - Route polylines

3. **Backend API Development**
   - Node.js/Express server
   - MySQL connection
   - RESTful APIs
   - Socket.IO for real-time

4. **Testing and Deployment**
   - Unit tests
   - Integration tests
   - Performance optimization
   - Play Store deployment

## API Endpoints (To be implemented)

### Authentication
- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/logout`

### Buses
- `GET /api/buses`
- `GET /api/buses/:id`
- `GET /api/buses/track/:busNumber`
- `PUT /api/buses/:id/location`

### Routes
- `GET /api/routes`
- `GET /api/routes/:id`
- `GET /api/routes/search?origin=X&destination=Y`

### Schedules
- `GET /api/schedules/:routeId`
- `GET /api/schedules/next-buses`

### Passes
- `POST /api/passes`
- `GET /api/passes/user/:userId`

### Feedback
- `POST /api/feedback`
- `GET /api/feedback/depot/:depotId`

## Contributing
This is a social relevant project aimed at improving public transportation in Karnataka. Contributions are welcome!

## License
MIT License

## Contact
For issues or queries, please contact the development team.

---

**Implemented by**: SRP Development Team  
**Version**: 1.0.0  
**Last Updated**: December 2025
