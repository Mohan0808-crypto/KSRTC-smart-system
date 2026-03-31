-- ============================================
-- ASSIGN DRIVERS TO BUSES
-- ============================================

USE ksrtc_tracking;

-- Driver 1 (driver1) -> Bus KA-5000
-- Find driver ID for driver1
SELECT @driver1_id := id FROM drivers WHERE user_id = (SELECT id FROM users WHERE username = 'driver1') LIMIT 1;
SELECT @bus_5000_id := id FROM buses WHERE bus_number = 'KA-5000' LIMIT 1;

-- Update schedule to assign driver 1 to KA-5000 route
UPDATE schedules 
SET bus_id = @bus_5000_id 
WHERE route_id = (SELECT id FROM routes WHERE route_name = 'Bangalore - Mysore' LIMIT 1) 
LIMIT 1;

-- Driver 2 (driver2) -> Bus KA-5002
-- Find driver ID for driver2 (or create if needed)
SELECT @driver2_id := id FROM drivers WHERE user_id = (SELECT id FROM users WHERE username = 'driver2') LIMIT 1;
SELECT @bus_5002_id := id FROM buses WHERE bus_number = 'KA-5002' LIMIT 1;

-- If driver2 doesn't exist, create it
INSERT INTO drivers (user_id, license_number, experience_years, current_status) 
SELECT 103, 'DL-2024-002', 3, 'available'
WHERE NOT EXISTS (SELECT 1 FROM drivers WHERE user_id = 103);

-- Create test user for driver2 if needed
INSERT INTO users (name, email, phone, password_hash, user_type) 
VALUES ('Driver Two', 'driver2@ksrtc.com', '9123456792', '$2a$10$test_hash_driver2', 'driver')
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- ============================================
-- VERIFY CURRENT ASSIGNMENTS
-- ============================================

-- Check current buses
SELECT id, bus_number, bus_type, total_seats FROM buses WHERE bus_number IN ('KA-5000', 'KA-5001', 'KA-5002');

-- Check drivers
SELECT d.id, u.name, u.username, d.license_number, d.current_status 
FROM drivers d 
JOIN users u ON d.user_id = u.id 
WHERE u.username IN ('driver1', 'driver2');

-- Check live locations
SELECT bus_no, latitude, longitude, crowd_level, next_stop, updated_at 
FROM bus_live_locations;

-- Check schedules with bus assignments
SELECT s.id, s.day_of_week, s.departure_time, s.arrival_time, 
       b.bus_number, r.route_name 
FROM schedules s 
JOIN buses b ON s.bus_id = b.id 
JOIN routes r ON s.route_id = r.id 
ORDER BY s.day_of_week;

-- ============================================
-- SETUP DRIVER ASSIGNMENTS FOR TODAY
-- ============================================

-- Get today's day of week (example: assign for Monday schedule)
-- Driver 1 -> Route to Mysore (KA-5000)
INSERT INTO driver_assignments (driver_id, schedule_id, assignment_date, shift_start_time, shift_end_time, status)
SELECT 
  d.id,
  s.id,
  CURDATE(),
  s.departure_time,
  s.arrival_time,
  'scheduled'
FROM drivers d
JOIN users u ON d.user_id = u.id
JOIN schedules s ON s.bus_id = (SELECT id FROM buses WHERE bus_number = 'KA-5000')
WHERE u.username = 'driver1'
AND NOT EXISTS (
  SELECT 1 FROM driver_assignments 
  WHERE driver_id = d.id 
  AND assignment_date = CURDATE()
)
LIMIT 1;

-- Driver 2 -> Route to Chikmagalur (KA-5002)
INSERT INTO driver_assignments (driver_id, schedule_id, assignment_date, shift_start_time, shift_end_time, status)
SELECT 
  d.id,
  s.id,
  CURDATE(),
  s.departure_time,
  s.arrival_time,
  'scheduled'
FROM drivers d
JOIN users u ON d.user_id = u.id
JOIN schedules s ON s.bus_id = (SELECT id FROM buses WHERE bus_number = 'KA-5002')
WHERE u.username = 'driver2'
AND NOT EXISTS (
  SELECT 1 FROM driver_assignments 
  WHERE driver_id = d.id 
  AND assignment_date = CURDATE()
)
LIMIT 1;

-- ============================================
-- INITIALIZE LIVE LOCATIONS FOR ALL BUSES
-- ============================================

-- KA-5000: Driver 1 starting point (current location)
INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) 
VALUES ('KA-5000', 12.671244610387896, 77.45863357819509, 0, 'Bangalore Main')
ON DUPLICATE KEY UPDATE 
  latitude = VALUES(latitude),
  longitude = VALUES(longitude),
  crowd_level = VALUES(crowd_level),
  next_stop = VALUES(next_stop);

-- KA-5002: Driver 2 starting point (different location)
INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) 
VALUES ('KA-5002', 12.676330, 77.439050, 0, 'Marathahalli')
ON DUPLICATE KEY UPDATE 
  latitude = VALUES(latitude),
  longitude = VALUES(longitude),
  crowd_level = VALUES(crowd_level),
  next_stop = VALUES(next_stop);

-- KA-5001: Default location
INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) 
VALUES ('KA-5001', 12.934300, 77.610710, 0, 'Whitefield')
ON DUPLICATE KEY UPDATE 
  latitude = VALUES(latitude),
  longitude = VALUES(longitude),
  crowd_level = VALUES(crowd_level),
  next_stop = VALUES(next_stop);

-- ============================================
-- SUMMARY
-- ============================================

SELECT '✅ Driver Assignments Complete' as Status;
SELECT '📍 Driver 1 (driver1) -> KA-5000' as Assignment1;
SELECT '📍 Driver 2 (driver2) -> KA-5002' as Assignment2;
SELECT '✅ Live locations initialized for all buses' as Status2;
