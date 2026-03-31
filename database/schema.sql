-- KSRTC Smart Transportation System Database Schema

-- Users Table
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(150) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role ENUM('USER', 'DEPOT', 'DRIVER', 'SUPER_ADMIN') NOT NULL,
    phone VARCHAR(15),
    depot_id INT NULL,
    depot_location VARCHAR(100) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    is_active BOOLEAN DEFAULT TRUE,
    INDEX idx_role (role),
    INDEX idx_depot (depot_id)
);

-- Depots Table
CREATE TABLE IF NOT EXISTS depots (
    id INT AUTO_INCREMENT PRIMARY KEY,
    depot_name VARCHAR(100) NOT NULL,
    location VARCHAR(100) NOT NULL UNIQUE,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    phone VARCHAR(15),
    email VARCHAR(150),
    total_buses INT DEFAULT 0,
    active_buses INT DEFAULT 0,
    total_drivers INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_location (location)
);

-- Routes Table
CREATE TABLE IF NOT EXISTS routes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    route_id VARCHAR(50) NOT NULL UNIQUE,
    route_name VARCHAR(200) NOT NULL,
    origin VARCHAR(100) NOT NULL,
    destination VARCHAR(100) NOT NULL,
    distance DECIMAL(8, 2) NOT NULL,
    estimated_duration INT NOT NULL COMMENT 'Duration in minutes',
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_route_id (route_id),
    INDEX idx_origin_dest (origin, destination)
);

-- Route Stops Table
CREATE TABLE IF NOT EXISTS route_stops (
    id INT AUTO_INCREMENT PRIMARY KEY,
    route_id VARCHAR(50) NOT NULL,
    stop_name VARCHAR(150) NOT NULL,
    latitude DECIMAL(10, 8) NOT NULL,
    longitude DECIMAL(11, 8) NOT NULL,
    stop_order INT NOT NULL,
    estimated_minutes_from_origin INT NOT NULL,
    FOREIGN KEY (route_id) REFERENCES routes(route_id) ON DELETE CASCADE,
    INDEX idx_route_id (route_id)
);

-- Drivers Table
CREATE TABLE IF NOT EXISTS drivers (
    id INT AUTO_INCREMENT PRIMARY KEY,
    driver_name VARCHAR(100) NOT NULL,
    license_number VARCHAR(50) NOT NULL UNIQUE,
    phone VARCHAR(15) NOT NULL,
    depot_id INT NOT NULL,
    depot_location VARCHAR(100),
    current_bus_id INT NULL,
    current_bus_number VARCHAR(20) NULL,
    current_route VARCHAR(50) NULL,
    is_on_trip BOOLEAN DEFAULT FALSE,
    trip_start_time TIMESTAMP NULL,
    last_location_update TIMESTAMP NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (depot_id) REFERENCES depots(id),
    INDEX idx_depot (depot_id),
    INDEX idx_license (license_number)
);

-- Buses Table
CREATE TABLE IF NOT EXISTS buses (
    id INT AUTO_INCREMENT PRIMARY KEY,
    bus_number VARCHAR(20) NOT NULL UNIQUE,
    number_plate VARCHAR(20) NOT NULL UNIQUE,
    bus_type ENUM('EXPRESS', 'NON_EXPRESS') NOT NULL,
    route_id VARCHAR(50) NOT NULL,
    depot_id INT NOT NULL,
    driver_id INT NULL,
    driver_name VARCHAR(100) NULL,
    status ENUM('ON_TIME', 'DELAYED', 'FAST', 'TRAFFIC') DEFAULT 'ON_TIME',
    current_lat DECIMAL(10, 8) NULL,
    current_lng DECIMAL(11, 8) NULL,
    last_updated TIMESTAMP NULL,
    crowd_level INT DEFAULT 0 COMMENT 'Crowd percentage 0-100',
    next_stop VARCHAR(150) NULL,
    estimated_arrival TIMESTAMP NULL,
    delay_minutes INT DEFAULT 0,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (route_id) REFERENCES routes(route_id),
    FOREIGN KEY (depot_id) REFERENCES depots(id),
    FOREIGN KEY (driver_id) REFERENCES drivers(id) ON DELETE SET NULL,
    INDEX idx_bus_number (bus_number),
    INDEX idx_route (route_id),
    INDEX idx_depot (depot_id),
    INDEX idx_driver (driver_id)
);

-- Schedules Table
CREATE TABLE IF NOT EXISTS schedules (
    id INT AUTO_INCREMENT PRIMARY KEY,
    route_id VARCHAR(50) NOT NULL,
    bus_type ENUM('EXPRESS', 'NON_EXPRESS') NOT NULL,
    departure_time TIME NOT NULL,
    arrival_time TIME NOT NULL,
    frequency_minutes INT NOT NULL,
    operating_days VARCHAR(100) DEFAULT 'ALL' COMMENT 'ALL, WEEKDAYS, WEEKENDS, or specific days',
    is_festival_schedule BOOLEAN DEFAULT FALSE,
    festival_start_date DATE NULL,
    festival_end_date DATE NULL,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (route_id) REFERENCES routes(route_id) ON DELETE CASCADE,
    INDEX idx_route_id (route_id),
    INDEX idx_bus_type (bus_type)
);

-- Passes Table
CREATE TABLE IF NOT EXISTS passes (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    pass_type ENUM('DAILY', 'WEEKLY', 'MONTHLY') NOT NULL,
    origin VARCHAR(100) NOT NULL,
    destination VARCHAR(100) NOT NULL,
    distance DECIMAL(8, 2) NOT NULL,
    fare DECIMAL(10, 2) NOT NULL,
    amount DECIMAL(10, 2) NULL,
    purchase_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    start_date DATE NULL,
    end_date DATE NULL,
    valid_from DATE NOT NULL,
    valid_until DATE NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    payment_method VARCHAR(50),
    transaction_id VARCHAR(100),
    payment_status VARCHAR(50) DEFAULT 'pending',
    document_type VARCHAR(100),
    document_number VARCHAR(100),
    document_last_digits VARCHAR(10),
    is_approved TINYINT DEFAULT 0,
    co2_saved DECIMAL(10, 2) DEFAULT 0.0 COMMENT 'CO2 saved in kg',
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_id (user_id),
    INDEX idx_validity (valid_from, valid_until),
    INDEX idx_payment_status (payment_status),
    INDEX idx_end_date (end_date)
);

-- Feedback Table
CREATE TABLE IF NOT EXISTS feedback (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    username VARCHAR(100) NOT NULL,
    bus_id INT NULL,
    bus_number VARCHAR(20) NULL,
    route_id INT NULL,
    route_name VARCHAR(200) NULL,
    depot_id INT NULL,
    depot_location VARCHAR(100) NULL,
    rating DECIMAL(2, 1) NOT NULL CHECK (rating >= 0 AND rating <= 5),
    category ENUM('SERVICE', 'CLEANLINESS', 'DRIVER', 'PUNCTUALITY', 'SAFETY') NOT NULL,
    feedback_text TEXT NOT NULL,
    status ENUM('PENDING', 'REVIEWED', 'RESOLVED') DEFAULT 'PENDING',
    admin_response TEXT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    FOREIGN KEY (bus_id) REFERENCES buses(id) ON DELETE SET NULL,
    FOREIGN KEY (depot_id) REFERENCES depots(id) ON DELETE SET NULL,
    INDEX idx_user_id (user_id),
    INDEX idx_depot_id (depot_id),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
);

-- Notifications Table
CREATE TABLE IF NOT EXISTS notifications (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    title VARCHAR(200) NOT NULL,
    message TEXT NOT NULL,
    type ENUM('INFO', 'WARNING', 'DELAY', 'SCHEDULE_CHANGE') NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
    INDEX idx_user_id (user_id),
    INDEX idx_is_read (is_read)
);

-- Insert Default Super Admin
INSERT INTO users (username, email, password, role, is_active) 
VALUES ('superadmin', 'superadmin@ksrtc.com', 'admin123', 'SUPER_ADMIN', TRUE)
ON DUPLICATE KEY UPDATE username = username;

-- Insert Sample Depots
INSERT INTO depots (depot_name, location, latitude, longitude, phone, email, total_buses, active_buses, total_drivers) VALUES
('Bangalore Central Depot', 'Bangalore', 12.9716, 77.5946, '+91-9876543210', 'bangalore@ksrtc.com', 150, 120, 180),
('Mysore Main Depot', 'Mysore', 12.2958, 76.6394, '+91-9876543211', 'mysore@ksrtc.com', 100, 85, 120),
('Kolar Depot', 'Kolar', 13.1373, 78.1297, '+91-9876543212', 'kolar@ksrtc.com', 50, 40, 60),
('Hosur Depot', 'Hosur', 12.7409, 77.8253, '+91-9876543213', 'hosur@ksrtc.com', 60, 50, 75),
('Kollegal Depot', 'Kollegal', 12.1537, 77.1092, '+91-9876543214', 'kollegal@ksrtc.com', 45, 38, 55),
('MM Hills Depot', 'MM Hills', 12.2859, 77.2791, '+91-9876543215', 'mmhills@ksrtc.com', 30, 25, 40),
('Tumkuru Depot', 'Tumkuru', 13.3392, 77.1014, '+91-9876543216', 'tumkuru@ksrtc.com', 70, 60, 90),
('Belgaum Depot', 'Belgaum', 15.8497, 74.4977, '+91-9876543217', 'belgaum@ksrtc.com', 80, 70, 100),
('Tirupati Depot', 'Tirupati', 13.6288, 79.4192, '+91-9876543218', 'tirupati@ksrtc.com', 55, 48, 70),
('Kanakapura Depot', 'Kanakapura', 12.5411, 77.4155, '+91-9876543219', 'kanakapura@ksrtc.com', 40, 35, 50)
ON DUPLICATE KEY UPDATE depot_name = depot_name;
