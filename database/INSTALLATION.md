# Database Installation - Step by Step

## ✨ You now have a complete KSRTC database!

All files are in: `d:\SRP\database\`

---

## 🎯 Installation (Choose Your Method)

### ⭐ Method 1: Node.js (RECOMMENDED)

**Step 1:** Open terminal in database folder
```bash
cd d:\SRP\database
```

**Step 2:** Install MySQL package
```bash
npm install mysql2
```

**Step 3:** Run setup
```bash
node setup.js
```

**Step 4:** Enter credentials when prompted
```
MySQL Host (default: localhost): [Press Enter]
MySQL User (default: root): [Press Enter]
MySQL Password: [Enter your password or press Enter]
MySQL Port (default: 3306): [Press Enter]
```

**Result:** ✅ Database created automatically

---

### 📋 Method 2: Windows Batch File

**Step 1:** Open Command Prompt and navigate to
```bash
cd d:\SRP\database
```

**Step 2:** Run batch file
```bash
setup.bat
```

**Step 3:** Enter MySQL credentials when prompted

**Result:** ✅ Database created automatically

---

### 🔧 Method 3: Manual MySQL Command

**Step 1:** Open MySQL command line
```bash
mysql -u root -p
```

**Step 2:** Enter password and run
```bash
mysql -u root -p < d:\SRP\database\setup.sql
```

**Result:** ✅ Database created with all tables

---

## 📊 What Gets Created

### ✅ Database: `ksrtc_tracking`

### ✅ 19 Tables:
1. **users** - User accounts (passengers, drivers, admins)
2. **drivers** - Driver profiles
3. **buses** - Bus information
4. **routes** - Bus routes
5. **stops** - Route stops
6. **schedules** - Bus schedules
7. **driver_assignments** - Driver-Schedule assignments
8. **bus_live_locations** - Real-time GPS locations
9. **trips** - Active trips
10. **bookings** - Passenger bookings
11. **fares** - Fare rules
12. **passes** - Subscription passes
13. **feedback** - User feedback
14. **notifications** - Push notifications
15. **maintenance_logs** - Bus maintenance
16. **depots** - Depot locations
17. **bus_depot_assignment** - Bus-Depot assignments
18. **trip_route_coordinates** - GPS history
19. **analytics** - Performance metrics

### ✅ 3 Views (Pre-built Queries):
1. **v_active_buses_locations** - Active buses with GPS
2. **v_today_scheduled_trips** - Today's trips
3. **v_route_statistics** - Route statistics

### ✅ Sample Data:
- 3 Users (passenger, driver, admin)
- 3 Buses (KA-5000, KA-5001, KA-5002)
- 3 Routes (Bangalore to various cities)
- 7 Schedules (daily trips)
- 1 Driver assignment
- Live location for KA-5000

---

## ✔️ Verify Installation

After setup completes, verify everything:

### Check 1: Database Exists
```bash
mysql -u root -p
```

Then:
```sql
SHOW DATABASES;
-- Should show: ksrtc_tracking
```

### Check 2: Tables Created
```sql
USE ksrtc_tracking;
SHOW TABLES;
-- Should show 19 tables
```

### Check 3: Sample Data
```sql
SELECT * FROM users;
-- Should show 3 users
```

### Check 4: Live Locations
```sql
SELECT * FROM bus_live_locations;
-- Should show KA-5000 at 12.9716, 77.5946
```

### Check 5: Views
```sql
SHOW VIEWS;
-- Should show 3 views
```

---

## 🔗 Next: Update Backend Config

**File:** `backend/config/database.js`

Update with your MySQL credentials:

```javascript
const pool = mysql.createPool({
  host: 'localhost',      // MySQL server
  user: 'root',           // MySQL username
  password: 'your_pass',  // MySQL password
  database: 'ksrtc_tracking',  // Database name
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0
});
```

---

## 🚀 Ready to Go!

Once database is created and backend config updated:

### Start Backend:
```bash
cd d:\SRP\backend
npm start
```

Should show:
```
✅ Server running on port 3000
✅ Connected to database ksrtc_tracking
```

### Start Flutter App:
```bash
cd d:\SRP
flutter run -d chrome
```

---

## 🆘 Troubleshooting

### Problem: MySQL not installed
**Solution:** Download from mysql.com and install

### Problem: MySQL not running
**Solution:**
```bash
net start MySQL80
```

### Problem: Password error
**Solution:** Check MySQL password or reset:
```bash
mysql -u root
ALTER USER 'root'@'localhost' IDENTIFIED BY 'newpassword';
```

### Problem: Port 3306 in use
**Solution:**
```bash
netstat -ano | findstr :3306
taskkill /PID [PID] /F
net start MySQL80
```

### Problem: "Database already exists"
**Solution:** Drop and recreate:
```bash
mysql -u root -p -e "DROP DATABASE ksrtc_tracking;"
# Then re-run setup
```

---

## 📚 Documentation Files

In `d:\SRP\database\`:

| File | Purpose |
|------|---------|
| `setup.sql` | Complete database schema |
| `setup.js` | Node.js interactive setup |
| `setup.bat` | Windows batch setup |
| `README.md` | Full documentation |
| `QUICK_REFERENCE.md` | Quick commands |
| `DATABASE_COMPLETE_SETUP.md` | Complete guide |
| **This file** | Installation steps |

---

## 💡 Key Database Features

✅ **Real-time GPS tracking** - Track bus locations  
✅ **Route management** - Define routes and stops  
✅ **Schedule management** - Daily bus schedules  
✅ **Driver management** - Driver profiles and assignments  
✅ **Passenger bookings** - Ticket reservation system  
✅ **Fare calculation** - Dynamic pricing rules  
✅ **Trip analytics** - Track performance metrics  
✅ **User feedback** - Rating and review system  
✅ **Maintenance tracking** - Bus service records  
✅ **Depot management** - Multiple depot support  

---

## 🎉 Installation Complete!

Your database is ready for the KSRTC bus tracking system!

**Next:** Update backend config → Start backend → Run Flutter app

---

**Questions?** Check `README.md` or `QUICK_REFERENCE.md`
