-- ============================================
-- KSRTC BUS TRACKING SYSTEM - DATABASE SETUP
-- ============================================

-- Create Database
CREATE DATABASE IF NOT EXISTS ksrtc_tracking;
USE ksrtc_tracking;

-- ============================================
-- 1. USERS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS users (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  email VARCHAR(100) UNIQUE NOT NULL,
  phone VARCHAR(10) UNIQUE NOT NULL,
  password_hash VARCHAR(255) NOT NULL,
  user_type ENUM('user', 'driver', 'admin', 'super_admin') DEFAULT 'user',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_email (email),
  INDEX idx_phone (phone),
  INDEX idx_user_type (user_type)
);

-- ============================================
-- 2. DRIVERS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS drivers (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL UNIQUE,
  license_number VARCHAR(50) UNIQUE NOT NULL,
  license_expiry DATE,
  experience_years INT,
  phone_number VARCHAR(10),
  current_status ENUM('available', 'on_duty', 'off_duty', 'break') DEFAULT 'off_duty',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_status (current_status)
);

-- ============================================
-- 3. BUSES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS buses (
  id INT PRIMARY KEY AUTO_INCREMENT,
  bus_number VARCHAR(20) UNIQUE NOT NULL,
  registration_number VARCHAR(20) UNIQUE NOT NULL,
  bus_type ENUM('ordinary', 'express', 'semi_luxury', 'luxury') DEFAULT 'ordinary',
  total_seats INT NOT NULL DEFAULT 50,
  manufacturer VARCHAR(50),
  manufacturing_year INT,
  last_service_date DATE,
  next_service_date DATE,
  fuel_type ENUM('diesel', 'petrol', 'cng') DEFAULT 'diesel',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_bus_number (bus_number),
  INDEX idx_is_active (is_active)
);

-- ============================================
-- 4. ROUTES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS routes (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_number VARCHAR(20) UNIQUE NOT NULL,
  route_name VARCHAR(100) NOT NULL,
  origin VARCHAR(50) NOT NULL,
  destination VARCHAR(50) NOT NULL,
  distance_km DECIMAL(6, 2),
  estimated_duration_hours DECIMAL(4, 2),
  total_stops INT,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_route_number (route_number),
  INDEX idx_origin (origin),
  INDEX idx_destination (destination)
);

-- ============================================
-- 5. STOPS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS stops (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_id INT NOT NULL,
  stop_name VARCHAR(100) NOT NULL,
  stop_latitude DECIMAL(10, 8) NOT NULL,
  stop_longitude DECIMAL(11, 8) NOT NULL,
  stop_sequence INT NOT NULL,
  estimated_arrival_minutes INT,
  is_major_stop BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE,
  UNIQUE KEY unique_route_sequence (route_id, stop_sequence),
  INDEX idx_stop_name (stop_name),
  SPATIAL INDEX idx_location (stop_latitude, stop_longitude)
);

-- ============================================
-- 6. SCHEDULES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS schedules (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_id INT NOT NULL,
  bus_id INT NOT NULL,
  departure_time TIME NOT NULL,
  arrival_time TIME NOT NULL,
  day_of_week ENUM('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday') NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE,
  FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE CASCADE,
  INDEX idx_route_id (route_id),
  INDEX idx_bus_id (bus_id),
  INDEX idx_day_of_week (day_of_week)
);

-- ============================================
-- 7. DRIVER ASSIGNMENTS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS driver_assignments (
  id INT PRIMARY KEY AUTO_INCREMENT,
  driver_id INT NOT NULL,
  schedule_id INT NOT NULL,
  assignment_date DATE NOT NULL,
  shift_start_time TIME,
  shift_end_time TIME,
  status ENUM('scheduled', 'completed', 'cancelled', 'no_show') DEFAULT 'scheduled',
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (driver_id) REFERENCES drivers(id) ON DELETE CASCADE,
  FOREIGN KEY (schedule_id) REFERENCES schedules(id) ON DELETE CASCADE,
  UNIQUE KEY unique_driver_schedule (driver_id, schedule_id, assignment_date),
  INDEX idx_assignment_date (assignment_date),
  INDEX idx_status (status)
);

-- ============================================
-- 8. BUS LIVE LOCATIONS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS bus_live_locations (
  bus_no VARCHAR(20) PRIMARY KEY,
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  crowd_level INT DEFAULT 0,
  next_stop VARCHAR(100),
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (bus_no) REFERENCES buses(bus_number) ON DELETE CASCADE,
  SPATIAL INDEX idx_location (latitude, longitude),
  INDEX idx_updated_at (updated_at)
);

-- ============================================
-- 9. TRIPS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS trips (
  id INT PRIMARY KEY AUTO_INCREMENT,
  schedule_id INT NOT NULL,
  bus_id INT NOT NULL,
  driver_id INT NOT NULL,
  trip_date DATE NOT NULL,
  start_time TIMESTAMP,
  end_time TIMESTAMP,
  passengers_boarded INT DEFAULT 0,
  passengers_deboarded INT DEFAULT 0,
  total_revenue DECIMAL(10, 2) DEFAULT 0,
  status ENUM('scheduled', 'in_progress', 'completed', 'cancelled') DEFAULT 'scheduled',
  notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (schedule_id) REFERENCES schedules(id) ON DELETE CASCADE,
  FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE CASCADE,
  FOREIGN KEY (driver_id) REFERENCES drivers(id) ON DELETE CASCADE,
  INDEX idx_trip_date (trip_date),
  INDEX idx_status (status)
);

-- ============================================
-- 10. BOOKINGS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS bookings (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  schedule_id INT NOT NULL,
  booking_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  from_stop VARCHAR(100),
  to_stop VARCHAR(100),
  seats_booked INT NOT NULL,
  total_fare DECIMAL(10, 2),
  payment_status ENUM('pending', 'completed', 'cancelled', 'refunded') DEFAULT 'pending',
  booking_status ENUM('confirmed', 'waiting', 'cancelled') DEFAULT 'confirmed',
  reference_number VARCHAR(50) UNIQUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (schedule_id) REFERENCES schedules(id) ON DELETE CASCADE,
  INDEX idx_user_id (user_id),
  INDEX idx_booking_date (booking_date),
  INDEX idx_payment_status (payment_status)
);

-- ============================================
-- 11. FARES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS fares (
  id INT PRIMARY KEY AUTO_INCREMENT,
  route_id INT NOT NULL,
  from_stop_id INT NOT NULL,
  to_stop_id INT NOT NULL,
  base_fare DECIMAL(8, 2) NOT NULL,
  weekend_fare DECIMAL(8, 2),
  holiday_fare DECIMAL(8, 2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE CASCADE,
  FOREIGN KEY (from_stop_id) REFERENCES stops(id) ON DELETE CASCADE,
  FOREIGN KEY (to_stop_id) REFERENCES stops(id) ON DELETE CASCADE,
  INDEX idx_route_id (route_id)
);

-- ============================================
-- 12. PASSES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS passes (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  pass_type ENUM('daily', 'weekly', 'monthly') NOT NULL,
  route_id INT,
  price DECIMAL(10, 2),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  is_active BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (route_id) REFERENCES routes(id) ON DELETE SET NULL,
  INDEX idx_user_id (user_id),
  INDEX idx_is_active (is_active)
);

-- ============================================
-- 13. FEEDBACK TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS feedback (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  trip_id INT,
  rating INT CHECK (rating >= 1 AND rating <= 5),
  comment TEXT,
  feedback_type ENUM('service', 'driver', 'bus', 'route', 'other') DEFAULT 'service',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE SET NULL,
  INDEX idx_created_at (created_at),
  INDEX idx_rating (rating)
);

-- ============================================
-- 14. NOTIFICATIONS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS notifications (
  id INT PRIMARY KEY AUTO_INCREMENT,
  user_id INT NOT NULL,
  title VARCHAR(100),
  message TEXT,
  notification_type ENUM('booking', 'schedule', 'alert', 'promotion', 'system') DEFAULT 'system',
  is_read BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  INDEX idx_user_id (user_id),
  INDEX idx_is_read (is_read),
  INDEX idx_created_at (created_at)
);

-- ============================================
-- 15. MAINTENANCE LOGS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS maintenance_logs (
  id INT PRIMARY KEY AUTO_INCREMENT,
  bus_id INT NOT NULL,
  maintenance_type ENUM('regular', 'repair', 'inspection') NOT NULL,
  description TEXT,
  cost DECIMAL(10, 2),
  maintenance_date DATE NOT NULL,
  completion_date DATE,
  status ENUM('scheduled', 'in_progress', 'completed') DEFAULT 'scheduled',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE CASCADE,
  INDEX idx_maintenance_date (maintenance_date),
  INDEX idx_status (status)
);

-- ============================================
-- 16. DEPOTS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS depots (
  id INT PRIMARY KEY AUTO_INCREMENT,
  name VARCHAR(100) NOT NULL,
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  address TEXT,
  city VARCHAR(50),
  phone VARCHAR(10),
  manager_name VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_city (city),
  SPATIAL INDEX idx_location (latitude, longitude)
);

-- ============================================
-- 17. BUS DEPOT ASSIGNMENT TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS bus_depot_assignment (
  id INT PRIMARY KEY AUTO_INCREMENT,
  bus_id INT NOT NULL,
  depot_id INT NOT NULL,
  assignment_date DATE NOT NULL,
  is_current BOOLEAN DEFAULT TRUE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE CASCADE,
  FOREIGN KEY (depot_id) REFERENCES depots(id) ON DELETE CASCADE,
  INDEX idx_bus_id (bus_id),
  INDEX idx_depot_id (depot_id)
);

-- ============================================
-- 18. TRIP ROUTE COORDINATES TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS trip_route_coordinates (
  id INT PRIMARY KEY AUTO_INCREMENT,
  trip_id INT NOT NULL,
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  recorded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE CASCADE,
  SPATIAL INDEX idx_location (latitude, longitude),
  INDEX idx_trip_id (trip_id)
);

-- ============================================
-- 19. ANALYTICS TABLE
-- ============================================
CREATE TABLE IF NOT EXISTS analytics (
  id INT PRIMARY KEY AUTO_INCREMENT,
  trip_id INT,
  metric_type ENUM('passengers', 'revenue', 'delay', 'fuel') NOT NULL,
  metric_value DECIMAL(10, 2),
  recorded_date DATE,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (trip_id) REFERENCES trips(id) ON DELETE SET NULL,
  INDEX idx_metric_type (metric_type),
  INDEX idx_recorded_date (recorded_date)
);

-- ============================================
-- INDEXES FOR OPTIMIZATION
-- ============================================
ALTER TABLE users ADD INDEX idx_created_at (created_at);
ALTER TABLE buses ADD INDEX idx_registration_number (registration_number);
ALTER TABLE schedules ADD UNIQUE INDEX unique_schedule (route_id, bus_id, departure_time, day_of_week);
ALTER TABLE bookings ADD INDEX idx_schedule_id (schedule_id);

-- ============================================
-- CREATE VIEWS FOR COMMON QUERIES
-- ============================================

-- View: Active buses with current locations
CREATE OR REPLACE VIEW v_active_buses_locations AS
SELECT 
  b.id,
  b.bus_number,
  b.registration_number,
  b.bus_type,
  b.total_seats,
  bl.latitude,
  bl.longitude,
  bl.crowd_level,
  bl.next_stop,
  bl.updated_at
FROM buses b
LEFT JOIN bus_live_locations bl ON b.bus_number = bl.bus_no
WHERE b.is_active = TRUE;

-- View: Today's scheduled trips
CREATE OR REPLACE VIEW v_today_scheduled_trips AS
SELECT 
  t.id,
  t.trip_date,
  s.route_id,
  s.departure_time,
  s.arrival_time,
  b.bus_number,
  d.user_id as driver_id,
  u.name as driver_name,
  r.route_name,
  t.status
FROM trips t
JOIN schedules s ON t.schedule_id = s.id
JOIN buses b ON t.bus_id = b.id
JOIN drivers d ON t.driver_id = d.id
JOIN users u ON d.user_id = u.id
JOIN routes r ON s.route_id = r.id
WHERE t.trip_date = CURDATE()
ORDER BY s.departure_time;

-- View: Route statistics
CREATE OR REPLACE VIEW v_route_statistics AS
SELECT 
  r.id,
  r.route_number,
  r.route_name,
  COUNT(DISTINCT s.id) as scheduled_buses,
  AVG(b.total_seats) as avg_bus_capacity,
  r.distance_km,
  r.total_stops
FROM routes r
LEFT JOIN schedules s ON r.id = s.route_id
LEFT JOIN buses b ON s.bus_id = b.id
WHERE r.is_active = TRUE
GROUP BY r.id, r.route_number, r.route_name, r.distance_km, r.total_stops;

-- ============================================
-- SAMPLE DATA (Optional)
-- ============================================

-- Insert sample users
INSERT INTO users (name, email, phone, password_hash, user_type) VALUES
('Test User', 'testuser@gmail.com', '9123456789', '$2a$10$test_hash_user', 'user'),
('Driver One', 'driver1@ksrtc.com', '9123456790', '$2a$10$test_hash_driver', 'driver'),
('Admin User', 'admin@ksrtc.com', '9123456791', '$2a$10$test_hash_admin', 'admin')
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample buses
INSERT INTO buses (bus_number, registration_number, bus_type, total_seats) VALUES
('KA-5000', 'KA-01-AB-5000', 'express', 50),
('KA-5001', 'KA-01-AB-5001', 'semi_luxury', 45),
('KA-5002', 'KA-01-AB-5002', 'ordinary', 52)
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample routes
INSERT INTO routes (route_number, route_name, origin, destination, distance_km, estimated_duration_hours, total_stops) VALUES
('R001', 'Bangalore - Mysore', 'Bangalore', 'Mysore', 150.5, 3.5, 8),
('R002', 'Bangalore - Chikmagalur', 'Bangalore', 'Chikmagalur', 240.0, 5.0, 12),
('R003', 'Bangalore - Belgaum', 'Bangalore', 'Belgaum', 320.0, 6.0, 10)
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample stops for Route 1
INSERT INTO stops (route_id, stop_name, stop_latitude, stop_longitude, stop_sequence, estimated_arrival_minutes, is_major_stop) 
SELECT 1, 'Bangalore Main', 12.9716, 77.5946, 1, 0, TRUE
UNION ALL
SELECT 1, 'Whitefield', 12.9698, 77.7499, 2, 30, FALSE
UNION ALL
SELECT 1, 'Mysore Stop', 12.2958, 76.6394, 8, 210, TRUE
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample schedules
INSERT INTO schedules (route_id, bus_id, departure_time, arrival_time, day_of_week, is_active) VALUES
(1, 1, '06:00:00', '09:30:00', 'Monday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Tuesday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Wednesday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Thursday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Friday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Saturday', TRUE),
(1, 1, '06:00:00', '09:30:00', 'Sunday', TRUE)
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample driver
INSERT INTO drivers (user_id, license_number, license_expiry, experience_years, phone_number, current_status) VALUES
(2, 'DL-2024-001', '2027-12-31', 5, '9123456790', 'available')
ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP;

-- Insert sample live location
INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) VALUES
('KA-5000', 12.9716, 77.5946, 35, 'Whitefield')
ON DUPLICATE KEY UPDATE latitude = VALUES(latitude), longitude = VALUES(longitude), crowd_level = VALUES(crowd_level), next_stop = VALUES(next_stop);

-- ============================================
-- COMPLETION
-- ============================================
SELECT 'Database setup completed successfully!' as Status;
