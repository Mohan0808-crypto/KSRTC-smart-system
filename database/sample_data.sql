-- Insert Sample Routes

-- Bangalore Routes
INSERT INTO routes (route_id, route_name, origin, destination, distance, estimated_duration) VALUES
('BLR-KLG-001', 'Bangalore - Kollegal', 'Bangalore', 'Kollegal', 95.0, 150),
('BLR-HSR-001', 'Bangalore - Hosur', 'Bangalore', 'Hosur', 45.0, 60),
('BLR-KDG-001', 'Bangalore - Kudlu Gate', 'Bangalore', 'Kudlu Gate', 15.0, 30),
('BLR-KNK-001', 'Bangalore - Kanakapura', 'Bangalore', 'Kanakapura', 55.0, 90),
('BLR-MMH-001', 'Bangalore - MM Hills', 'Bangalore', 'MM Hills', 125.0, 240),
('BLR-BLG-001', 'Bangalore - Belgaum', 'Bangalore', 'Belgaum', 502.0, 600),
('BLR-TRP-001', 'Bangalore - Tirupati', 'Bangalore', 'Tirupati', 250.0, 300),

-- Mysore Routes
('MYS-TUM-001', 'Mysore - Tumkuru', 'Mysore', 'Tumkuru', 120.0, 180),
('MYS-KLG-001', 'Mysore - Kollegal', 'Mysore', 'Kollegal', 70.0, 105),

-- Kollegal Routes
('KLG-BLR-001', 'Kollegal - Bangalore', 'Kollegal', 'Bangalore', 95.0, 150),
('KLG-MYS-001', 'Kollegal - Mysore', 'Kollegal', 'Mysore', 70.0, 105),

-- Hosur Routes
('HSR-BLR-001', 'Hosur - Bangalore', 'Hosur', 'Bangalore', 45.0, 60),

-- Kanakapura Routes
('KNK-BLR-001', 'Kanakapura - Bangalore', 'Kanakapura', 'Bangalore', 55.0, 90),
('KNK-KLG-001', 'Kanakapura - Kollegal', 'Kanakapura', 'Kollegal', 75.0, 120),
('KNK-MYS-001', 'Kanakapura - Mysore', 'Kanakapura', 'Mysore', 110.0, 165),

-- Kudlu Gate Routes
('KDG-BLR-001', 'Kudlu Gate - Bangalore', 'Kudlu Gate', 'Bangalore', 15.0, 30),

-- MM Hills Routes
('MMH-BLR-001', 'MM Hills - Bangalore', 'MM Hills', 'Bangalore', 125.0, 240),

-- Tirupati Routes
('TRP-BLR-001', 'Tirupati - Bangalore', 'Tirupati', 'Bangalore', 250.0, 300),

-- Kolar Routes
('KLR-BLR-001', 'Kolar - Bangalore', 'Kolar', 'Bangalore', 68.0, 90)
ON DUPLICATE KEY UPDATE route_id = route_id;

-- Insert Route Stops (Sample for BLR-KLG-001)
INSERT INTO route_stops (route_id, stop_name, latitude, longitude, stop_order, estimated_minutes_from_origin) VALUES
('BLR-KLG-001', 'Bangalore Central', 12.9716, 77.5946, 1, 0),
('BLR-KLG-001', 'Electronic City', 12.8456, 77.6603, 2, 25),
('BLR-KLG-001', 'Anekal', 12.7111, 77.6956, 3, 45),
('BLR-KLG-001', 'Kanakapura Road Junction', 12.6503, 77.5503, 4, 70),
('BLR-KLG-001', 'Sathanur', 12.4503, 77.3503, 5, 100),
('BLR-KLG-001', 'Kollegal', 12.1537, 77.1092, 6, 150)
ON DUPLICATE KEY UPDATE route_id = route_id;

-- Insert Sample Schedules

-- Bangalore - Kollegal (Non-Express: Every 10 minutes mixed)
INSERT INTO schedules (route_id, bus_type, departure_time, arrival_time, frequency_minutes, operating_days) VALUES
('BLR-KLG-001', 'NON_EXPRESS', '04:00:00', '06:30:00', 10, 'ALL'),
('BLR-KLG-001', 'NON_EXPRESS', '04:05:00', '06:35:00', 10, 'ALL'),

-- Bangalore - Hosur (Non-Express: Every 10 minutes, Express: Every 30 minutes)
('BLR-HSR-001', 'NON_EXPRESS', '04:00:00', '05:00:00', 10, 'ALL'),
('BLR-HSR-001', 'EXPRESS', '04:00:00', '04:45:00', 30, 'ALL'),

-- Bangalore - Kudlu Gate (Non-Express: Every 1 hour)
('BLR-KDG-001', 'NON_EXPRESS', '04:00:00', '04:30:00', 60, 'ALL'),

-- Bangalore - Kanakapura (Non-Express & Express: Every 10 minutes mixed)
('BLR-KNK-001', 'NON_EXPRESS', '04:00:00', '05:30:00', 10, 'ALL'),
('BLR-KNK-001', 'EXPRESS', '04:00:00', '05:15:00', 10, 'ALL'),

-- Mysore - Tumkuru (Non-Express: Every 20 minutes, Express: Every 30 minutes)
('MYS-TUM-001', 'NON_EXPRESS', '04:00:00', '07:00:00', 20, 'ALL'),
('MYS-TUM-001', 'EXPRESS', '04:00:00', '06:30:00', 30, 'ALL'),

-- Kollegal - Bangalore (Non-Express: Every 10 minutes)
('KLG-BLR-001', 'NON_EXPRESS', '04:00:00', '06:30:00', 10, 'ALL'),

-- Kollegal - Mysore (Non-Express: Every 4 and 10 minutes, Express: Every 25-35 minutes)
('KLG-MYS-001', 'NON_EXPRESS', '04:00:00', '05:45:00', 4, 'ALL'),
('KLG-MYS-001', 'EXPRESS', '04:00:00', '05:30:00', 25, 'ALL'),

-- Hosur - Bangalore (Non-Express: Every 30 minutes, Express: Every 5 minutes)
('HSR-BLR-001', 'NON_EXPRESS', '04:00:00', '05:00:00', 30, 'ALL'),
('HSR-BLR-001', 'EXPRESS', '04:00:00', '04:45:00', 5, 'ALL'),

-- Kanakapura - Bangalore (Non-Express & Express: Every 10-20 minutes mixed)
('KNK-BLR-001', 'NON_EXPRESS', '04:00:00', '05:30:00', 10, 'ALL'),
('KNK-BLR-001', 'EXPRESS', '04:00:00', '05:15:00', 20, 'ALL'),

-- Kanakapura - Kollegal (Every 1 hour)
('KNK-KLG-001', 'NON_EXPRESS', '04:00:00', '06:00:00', 60, 'ALL'),

-- Kanakapura - Mysore (Express only: Every 1 hour)
('KNK-MYS-001', 'EXPRESS', '04:00:00', '06:45:00', 60, 'ALL'),

-- MM Hills - Bangalore (Non-Express: 5,10,15 minutes mixed daily, Express: Every 30 minutes on Mon, Sat, Sun)
('MMH-BLR-001', 'NON_EXPRESS', '04:00:00', '08:00:00', 10, 'ALL'),
('MMH-BLR-001', 'EXPRESS', '04:00:00', '07:00:00', 30, 'MONDAY,SATURDAY,SUNDAY'),

-- Bangalore - MM Hills (Non-Express: 8,15,20 minutes mixed daily, Express: Every 20 minutes on Mon, Sat, Sun)
('BLR-MMH-001', 'NON_EXPRESS', '04:00:00', '08:00:00', 15, 'ALL'),
('BLR-MMH-001', 'EXPRESS', '04:00:00', '07:00:00', 20, 'MONDAY,SATURDAY,SUNDAY'),

-- Bangalore - Belgaum (Express only: Every 20 minutes)
('BLR-BLG-001', 'EXPRESS', '04:00:00', '14:00:00', 20, 'ALL'),

-- Bangalore - Tirupati (Express only: Every 20 minutes)
('BLR-TRP-001', 'EXPRESS', '04:00:00', '09:00:00', 20, 'ALL'),

-- Tirupati - Bangalore (Express only: Every 30 minutes)
('TRP-BLR-001', 'EXPRESS', '04:00:00', '09:00:00', 30, 'ALL'),

-- Kolar - Bangalore (Non-Express: 5,8,30 minutes mixed, Express: Only Sat-Sun, every 5 hours)
('KLR-BLR-001', 'NON_EXPRESS', '04:00:00', '05:30:00', 8, 'ALL'),
('KLR-BLR-001', 'EXPRESS', '04:00:00', '05:00:00', 300, 'SATURDAY,SUNDAY'),

-- Kudlu Gate - Bangalore (Non-Express & Express: Every 20 minutes)
('KDG-BLR-001', 'NON_EXPRESS', '04:00:00', '04:30:00', 20, 'ALL'),
('KDG-BLR-001', 'EXPRESS', '04:00:00', '04:25:00', 20, 'ALL')
ON DUPLICATE KEY UPDATE route_id = route_id;
