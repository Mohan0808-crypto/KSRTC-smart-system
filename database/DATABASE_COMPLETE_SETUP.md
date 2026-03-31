# KSRTC Database Complete Setup

## 📦 What's Created

✅ **Complete SQL Database Schema** (19 tables)  
✅ **3 Database Views** for common queries  
✅ **Sample Data** for testing  
✅ **3 Setup Methods** (SQL, Batch, Node.js)  
✅ **Documentation** and troubleshooting guides  

---

## 🚀 Quick Start (Choose One)

### Method 1: Node.js (Recommended)
```bash
cd d:\SRP\database
npm install mysql2
node setup.js
```

### Method 2: Windows Batch
```bash
cd d:\SRP\database
setup.bat
```

### Method 3: Direct MySQL
```bash
mysql -u root -p < d:\SRP\database\setup.sql
```

---

## 📁 Database Files

```
d:\SRP\database\
├── setup.sql              ← Complete database schema (19 tables)
├── setup.js               ← Node.js setup script
├── setup.bat              ← Windows batch setup
├── README.md              ← Full documentation
├── QUICK_REFERENCE.md     ← Quick commands
└── schema.sql             ← Additional schema file
```

---

## 📊 Database Overview

**Database Name:** `ksrtc_tracking`  
**Tables:** 19  
**Views:** 3  
**Indexes:** 20+  
**Total Fields:** 200+  

### Table Categories

**User Management (3):**
- users
- drivers
- users permissions (implicit)

**Bus Management (4):**
- buses
- bus_live_locations (GPS)
- bus_depot_assignment
- maintenance_logs

**Route & Schedule (3):**
- routes
- stops
- schedules

**Trip Management (5):**
- trips
- driver_assignments
- bookings
- fares
- passes

**Analytics & Feedback (4):**
- feedback
- notifications
- analytics
- trip_route_coordinates

**Infrastructure (3):**
- depots
- (implied: sessions, tokens)

---

## 🗄️ Key Features

### Real-Time GPS Tracking
```sql
-- Table: bus_live_locations
SELECT bus_no, latitude, longitude, crowd_level, next_stop 
FROM bus_live_locations 
WHERE bus_no = 'KA-5000';
```

### Route Planning
```sql
-- View: v_route_statistics
SELECT route_name, total_stops, distance_km, avg_bus_capacity 
FROM v_route_statistics;
```

### Trip Management
```sql
-- Table: trips
bus_id, driver_id, schedule_id, trip_date, passengers_boarded, status
```

### Passenger Bookings
```sql
-- Table: bookings
user_id, schedule_id, from_stop, to_stop, seats_booked, total_fare, payment_status
```

### Driver Assignments
```sql
-- Table: driver_assignments
driver_id, schedule_id, assignment_date, status
```

---

## 🔐 Sample Credentials

### Default MySQL
- User: `root`
- Password: (empty)
- Host: `localhost`
- Port: `3306`

### Sample App Users
```sql
-- Passenger
Email: testuser@gmail.com
Phone: 9123456789

-- Driver
Email: driver1@ksrtc.com
Phone: 9123456790

-- Admin
Email: admin@ksrtc.com
Phone: 9123456791
```

---

## 📋 Sample Data Included

### Buses (3)
| Bus # | Type | Seats | Status |
|-------|------|-------|--------|
| KA-5000 | Express | 50 | Active |
| KA-5001 | Semi-luxury | 45 | Active |
| KA-5002 | Ordinary | 52 | Active |

### Routes (3)
| Route | Origin | Destination | Distance | Duration |
|-------|--------|-------------|----------|----------|
| R001 | Bangalore | Mysore | 150 km | 3.5 hrs |
| R002 | Bangalore | Chikmagalur | 240 km | 5 hrs |
| R003 | Bangalore | Belgaum | 320 km | 6 hrs |

### Live Locations (Sample)
- KA-5000: 12.9716°N, 77.5946°E (Bangalore)
- Next Stop: Whitefield
- Crowd Level: 35%

---

## 🔗 Integration Points

### Backend Config
**File:** `backend/config/database.js`

Must have these credentials:
```javascript
{
  host: 'localhost',
  user: 'root',
  password: 'your_password',
  database: 'ksrtc_tracking'
}
```

### APIs Connected
- `POST /location/updateLocation` → `bus_live_locations`
- `GET /location/trackBus/:busno` → `bus_live_locations`
- `POST /bookings` → `bookings`, `fares`
- `GET /schedules` → `schedules`, `routes`, `stops`
- `POST /feedback` → `feedback`

---

## ✅ Verification Checklist

After setup, verify:

```bash
# 1. Check database exists
mysql -u root -p -e "SHOW DATABASES;" | grep ksrtc_tracking

# 2. Check tables
mysql -u root -p ksrtc_tracking -e "SHOW TABLES;" | wc -l
# Should show 19 tables

# 3. Check sample data
mysql -u root -p ksrtc_tracking -e "SELECT * FROM buses;"
# Should show KA-5000, KA-5001, KA-5002

# 4. Check live locations
mysql -u root -p ksrtc_tracking -e "SELECT * FROM bus_live_locations;"
# Should show KA-5000 at 12.9716, 77.5946

# 5. Check views
mysql -u root -p ksrtc_tracking -e "SHOW VIEWS;"
# Should show v_active_buses_locations, v_today_scheduled_trips, v_route_statistics
```

---

## 🛠️ Maintenance Commands

### Backup Database
```bash
mysqldump -u root -p ksrtc_tracking > ksrtc_backup_$(date +%Y%m%d).sql
```

### Restore Database
```bash
mysql -u root -p ksrtc_tracking < ksrtc_backup_20260204.sql
```

### Reset Database
```bash
mysql -u root -p -e "DROP DATABASE ksrtc_tracking;"
node d:\SRP\database\setup.js
```

### Export Data
```bash
# Export buses
mysql -u root -p ksrtc_tracking -e "SELECT * FROM buses;" > buses.csv

# Export with headers
mysql -u root -p --headers ksrtc_tracking -e "SELECT * FROM bus_live_locations;" > locations.csv
```

---

## 📞 Troubleshooting

### Issue: MySQL Command Not Found
**Solution:**
```bash
# Add to PATH or use full path
"C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe" -u root -p
```

### Issue: Access Denied
**Solution:**
```bash
# Check MySQL is running
net start MySQL80

# Reset root password
mysql -u root -e "ALTER USER 'root'@'localhost' IDENTIFIED BY 'newpassword';"
```

### Issue: Database Exists Error
**Solution:**
```bash
# Drop and recreate
mysql -u root -p -e "DROP DATABASE ksrtc_tracking;"
node setup.js
```

### Issue: Port 3306 Already in Use
**Solution:**
```bash
# Find what's using port 3306
netstat -ano | findstr :3306

# Kill process (get PID from above)
taskkill /PID 5432 /F

# Restart MySQL
net start MySQL80
```

---

## 📚 Documentation Files

- **setup.sql** - Full database schema with 19 tables
- **setup.js** - Interactive Node.js setup (recommended)
- **setup.bat** - Windows batch setup script
- **README.md** - Comprehensive documentation
- **QUICK_REFERENCE.md** - Quick command reference
- **DATABASE_COMPLETE_SETUP.md** - This file

---

## 🎯 Next Steps

1. **Run Setup:**
   ```bash
   cd d:\SRP\database
   node setup.js
   ```

2. **Verify Installation:**
   ```sql
   USE ksrtc_tracking;
   SHOW TABLES;
   SELECT * FROM bus_live_locations;
   ```

3. **Update Backend Config:**
   - Edit `backend/config/database.js`
   - Set MySQL credentials

4. **Start Backend:**
   ```bash
   cd d:\SRP\backend
   npm start
   ```

5. **Run Flutter App:**
   ```bash
   flutter run -d chrome
   ```

---

## 📝 License & Notes

- Database optimized for KSRTC bus tracking system
- Includes sample data for development/testing
- Production: Replace sample data with real data
- Backup regularly before major changes

---

**Setup Created:** February 4, 2026  
**Status:** ✅ Ready to use  
**Support:** Check README.md or QUICK_REFERENCE.md
