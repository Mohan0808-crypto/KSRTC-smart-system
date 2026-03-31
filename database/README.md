# KSRTC Database Setup Guide

## Quick Start

### Option 1: Using Node.js (Recommended)

```bash
cd database
npm install mysql2
node setup.js
```

Then enter your MySQL credentials when prompted.

### Option 2: Using Windows Batch File

```bash
cd database
setup.bat
```

Then enter your MySQL credentials when prompted.

### Option 3: Manual MySQL Command

```bash
mysql -u root -p < setup.sql
```

## Database Schema

### 19 Tables Created:

1. **users** - All users (drivers, passengers, admins)
2. **drivers** - Driver information
3. **buses** - Bus fleet details
4. **routes** - Bus routes (Bangalore to other cities)
5. **stops** - Stops on each route
6. **schedules** - Bus schedules (time, day, frequency)
7. **driver_assignments** - Assign drivers to schedules
8. **bus_live_locations** - Real-time GPS location of buses
9. **trips** - Active trip records
10. **bookings** - Passenger bookings
11. **fares** - Fare calculation rules
12. **passes** - Pass subscriptions (daily, weekly, monthly)
13. **feedback** - User feedback and ratings
14. **notifications** - Push notifications
15. **maintenance_logs** - Bus maintenance records
16. **depots** - Depot locations
17. **bus_depot_assignment** - Bus to depot assignments
18. **trip_route_coordinates** - GPS track history
19. **analytics** - Performance metrics

### 3 Views Created:

1. **v_active_buses_locations** - Active buses with live locations
2. **v_today_scheduled_trips** - Today's scheduled trips
3. **v_route_statistics** - Route performance statistics

## Sample Data Included

### Users:
- Test User (testuser@gmail.com) - User account
- Driver One (driver1@ksrtc.com) - Driver account
- Admin User (admin@ksrtc.com) - Admin account

### Buses:
- KA-5000 (Express, 50 seats)
- KA-5001 (Semi-luxury, 45 seats)
- KA-5002 (Ordinary, 52 seats)

### Routes:
- R001: Bangalore → Mysore (150 km)
- R002: Bangalore → Chikmagalur (240 km)
- R003: Bangalore → Belgaum (320 km)

### Live Location:
- KA-5000 at 12.9716°N, 77.5946°E (Bangalore)

## Configuration

After database setup, update your Node.js backend:

**File: `backend/config/database.js`**

```javascript
const pool = mysql.createPool({
  host: 'localhost',
  user: 'root',
  password: 'your_password',
  database: 'ksrtc_tracking',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});
```

## Verify Installation

```bash
# Connect to database
mysql -u root -p

# Use database
USE ksrtc_tracking;

# Check tables
SHOW TABLES;

# Check sample data
SELECT * FROM users;
SELECT * FROM buses;
SELECT * FROM bus_live_locations;
```

Expected output: 19 tables with sample data

## Key Features

✅ **Real-time Location Tracking** - `bus_live_locations` table  
✅ **Driver Management** - `drivers` + `driver_assignments`  
✅ **Route & Schedule Management** - `routes`, `schedules`, `stops`  
✅ **Passenger Bookings** - `bookings`, `fares`, `passes`  
✅ **Trip Analytics** - `trips`, `analytics`, `trip_route_coordinates`  
✅ **Feedback System** - `feedback` table with ratings  
✅ **Notifications** - `notifications` for users  
✅ **Maintenance Tracking** - `maintenance_logs` for buses  
✅ **Depot Management** - `depots`, `bus_depot_assignment`  

## Troubleshooting

### Error: "mysql: command not found"
```bash
# Add MySQL to PATH or use full path
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p < setup.sql
```

### Error: "Access denied for user"
```bash
# Check MySQL is running
net start MySQL80  # For MySQL 8.0

# Use correct credentials
mysql -u root -p (then enter password)
```

### Error: "Database exists"
```bash
# Drop existing database (WARNING: Deletes all data)
DROP DATABASE ksrtc_tracking;

# Then run setup again
```

## Reset Database

To reset and recreate the database:

```bash
# Delete database
mysql -u root -p -e "DROP DATABASE IF EXISTS ksrtc_tracking;"

# Recreate
mysql -u root -p < setup.sql
```

## Need Help?

Check if MySQL is running:
```bash
# Windows
netstat -ano | findstr 3306

# Linux/Mac
lsof -i :3306
```

Start MySQL service:
```bash
# Windows
net start MySQL80

# Linux
sudo service mysql start

# Mac
brew services start mysql
```
