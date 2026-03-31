# KSRTC Database - Quick Reference

## 🚀 Setup in 1 Minute

```bash
cd d:\SRP\database
node setup.js
```

Then enter MySQL credentials (default: root / no password)

---

## 📊 Database Structure

**Database Name:** `ksrtc_tracking`

**Key Tables:**

| Table | Purpose | Key Fields |
|-------|---------|-----------|
| `users` | All users | id, name, email, phone, user_type |
| `buses` | Bus fleet | id, bus_number, total_seats, status |
| `drivers` | Driver info | id, user_id, license_number, status |
| `routes` | Bus routes | id, route_name, origin, destination |
| `schedules` | Trip schedule | route_id, bus_id, departure_time |
| `bus_live_locations` | Real-time GPS | bus_no, latitude, longitude |
| `bookings` | Passenger tickets | user_id, schedule_id, seats_booked |
| `trips` | Active trips | schedule_id, bus_id, driver_id, status |

---

## 🔗 Connection Details

**Backend Config:** `backend/config/database.js`

```javascript
const pool = mysql.createPool({
  host: 'localhost',
  user: 'root',
  password: 'your_password',
  database: 'ksrtc_tracking',
  connectionLimit: 10
});
```

---

## 📍 Sample Data

**Buses:**
- KA-5000 (Express, 50 seats) → 12.9716°N, 77.5946°E
- KA-5001 (Semi-luxury, 45 seats)
- KA-5002 (Ordinary, 52 seats)

**Routes:**
- R001: Bangalore → Mysore (150 km, 3.5 hrs)
- R002: Bangalore → Chikmagalur (240 km, 5 hrs)
- R003: Bangalore → Belgaum (320 km, 6 hrs)

**Users:**
- testuser@gmail.com / user
- driver1@ksrtc.com / driver
- admin@ksrtc.com / admin

---

## ✅ Verify Installation

```sql
USE ksrtc_tracking;
SHOW TABLES;          -- Should show 19 tables
SELECT * FROM users;  -- Should show 3 users
SELECT * FROM bus_live_locations;  -- Should show KA-5000
```

---

## 🛠️ Common Commands

**Reset Database:**
```bash
mysql -u root -p -e "DROP DATABASE ksrtc_tracking;"
node setup.js
```

**Backup Database:**
```bash
mysqldump -u root -p ksrtc_tracking > backup.sql
```

**Restore Database:**
```bash
mysql -u root -p < backup.sql
```

**View Live Bus Locations:**
```sql
SELECT * FROM v_active_buses_locations;
```

**View Today's Trips:**
```sql
SELECT * FROM v_today_scheduled_trips;
```

---

## 📋 APIs Using This Database

| API | Endpoint | Table |
|-----|----------|-------|
| Update Location | POST `/location/updateLocation` | bus_live_locations |
| Track Bus | GET `/location/trackBus/:busno` | bus_live_locations |
| Get Routes | GET `/routes` | routes, stops |
| Book Ticket | POST `/bookings` | bookings, fares |
| Get Schedule | GET `/schedule/:routeId` | schedules, buses |

---

## 🚨 Troubleshooting

**MySQL not running:**
```bash
net start MySQL80
```

**Connection refused:**
- Check MySQL is running
- Check port 3306 is not blocked
- Check credentials in config

**Table errors:**
- Drop database: `DROP DATABASE ksrtc_tracking;`
- Re-run: `node setup.js`

---

## 📞 Support

- Database setup docs: `database/README.md`
- Schema details: `database/setup.sql`
- Connection config: `backend/config/database.js`
