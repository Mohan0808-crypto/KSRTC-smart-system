#!/usr/bin/env node

/**
 * Driver Assignment Script
 * Assigns drivers to buses for real-time tracking
 * Driver 1 -> KA-5000
 * Driver 2 -> KA-5002
 */

const mysql = require('mysql2/promise');
const path = require('path');

async function assignDrivers() {
  const connection = await mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: '',
    database: 'ksrtc_tracking',
    multipleStatements: true
  });

  try {
    console.log('\n🔧 Setting up driver-bus assignments...\n');

    // 1. Ensure driver2 user exists
    await connection.execute(`
      INSERT INTO users (name, email, phone, password_hash, user_type) 
      VALUES ('Driver Two', 'driver2@ksrtc.com', '9123456792', '$2a$10$test_hash_driver2', 'driver')
      ON DUPLICATE KEY UPDATE updated_at = CURRENT_TIMESTAMP
    `);
    console.log('✅ User: driver2@ksrtc.com created/verified');

    // 2. Ensure driver2 record exists
    await connection.execute(`
      INSERT INTO drivers (user_id, license_number, experience_years, current_status) 
      SELECT u.id, 'DL-2024-002', 3, 'available'
      FROM users u
      WHERE u.username = 'driver2'
      AND NOT EXISTS (SELECT 1 FROM drivers WHERE user_id = u.id)
    `);
    console.log('✅ Driver: driver2 profile created/verified');

    // 3. Get driver IDs
    const [driver1] = await connection.execute(`
      SELECT d.id, d.user_id FROM drivers d 
      JOIN users u ON d.user_id = u.id 
      WHERE u.username = 'driver1'
    `);

    const [driver2] = await connection.execute(`
      SELECT d.id, d.user_id FROM drivers d 
      JOIN users u ON d.user_id = u.id 
      WHERE u.username = 'driver2'
    `);

    if (driver1.length === 0) throw new Error('Driver1 not found');
    if (driver2.length === 0) throw new Error('Driver2 not found');

    const driver1_id = driver1[0].id;
    const driver2_id = driver2[0].id;
    
    console.log(`✅ Found Driver 1: ID ${driver1_id}`);
    console.log(`✅ Found Driver 2: ID ${driver2_id}`);

    // 4. Get bus IDs
    const [bus5000] = await connection.execute(`
      SELECT id FROM buses WHERE bus_number = 'KA-5000'
    `);

    const [bus5002] = await connection.execute(`
      SELECT id FROM buses WHERE bus_number = 'KA-5002'
    `);

    if (bus5000.length === 0) throw new Error('Bus KA-5000 not found');
    if (bus5002.length === 0) throw new Error('Bus KA-5002 not found');

    const bus_5000_id = bus5000[0].id;
    const bus_5002_id = bus5002[0].id;

    console.log(`✅ Found Bus KA-5000: ID ${bus_5000_id}`);
    console.log(`✅ Found Bus KA-5002: ID ${bus_5002_id}`);

    // 5. Create driver assignments for today
    await connection.execute(`
      INSERT INTO driver_assignments (driver_id, schedule_id, assignment_date, status)
      SELECT 
        ?,
        s.id,
        CURDATE(),
        'scheduled'
      FROM schedules s
      WHERE s.bus_id = ?
      AND NOT EXISTS (
        SELECT 1 FROM driver_assignments 
        WHERE driver_id = ?
        AND assignment_date = CURDATE()
      )
      LIMIT 1
    `, [driver1_id, bus_5000_id, driver1_id]);

    console.log(`📍 Assigned Driver 1 to KA-5000 for today`);

    await connection.execute(`
      INSERT INTO driver_assignments (driver_id, schedule_id, assignment_date, status)
      SELECT 
        ?,
        s.id,
        CURDATE(),
        'scheduled'
      FROM schedules s
      WHERE s.bus_id = ?
      AND NOT EXISTS (
        SELECT 1 FROM driver_assignments 
        WHERE driver_id = ?
        AND assignment_date = CURDATE()
      )
      LIMIT 1
    `, [driver2_id, bus_5002_id, driver2_id]);

    console.log(`📍 Assigned Driver 2 to KA-5002 for today`);

    // 6. Initialize live locations
    await connection.execute(`
      INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) 
      VALUES (?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE 
        latitude = VALUES(latitude),
        longitude = VALUES(longitude),
        crowd_level = VALUES(crowd_level),
        next_stop = VALUES(next_stop)
    `, ['KA-5000', 12.671244610387896, 77.45863357819509, 0, 'Bangalore Main']);

    console.log(`📍 Live location initialized for KA-5000`);

    await connection.execute(`
      INSERT INTO bus_live_locations (bus_no, latitude, longitude, crowd_level, next_stop) 
      VALUES (?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE 
        latitude = VALUES(latitude),
        longitude = VALUES(longitude),
        crowd_level = VALUES(crowd_level),
        next_stop = VALUES(next_stop)
    `, ['KA-5002', 12.676330, 77.439050, 0, 'Marathahalli']);

    console.log(`📍 Live location initialized for KA-5002`);

    // 7. Verify setup
    const [assignments] = await connection.execute(`
      SELECT 
        d.id as driver_id,
        u.username as driver_name,
        b.bus_number,
        r.route_name,
        da.assignment_date,
        da.status
      FROM driver_assignments da
      JOIN drivers d ON da.driver_id = d.id
      JOIN users u ON d.user_id = u.id
      JOIN schedules s ON da.schedule_id = s.id
      JOIN buses b ON s.bus_id = b.id
      JOIN routes r ON s.route_id = r.id
      WHERE da.assignment_date = CURDATE()
    `);

    console.log('\n' + '='.repeat(60));
    console.log('📋 TODAY\'S DRIVER ASSIGNMENTS:');
    console.log('='.repeat(60));
    
    assignments.forEach(a => {
      console.log(`\n👤 ${a.driver_name.toUpperCase()}`);
      console.log(`   🚌 Bus: ${a.bus_number}`);
      console.log(`   🛣️  Route: ${a.route_name}`);
      console.log(`   📅 Date: ${a.assignment_date.toISOString().split('T')[0]}`);
      console.log(`   ✅ Status: ${a.status}`);
    });

    const [locations] = await connection.execute(`
      SELECT bus_no, latitude, longitude, crowd_level, next_stop, updated_at
      FROM bus_live_locations
      WHERE bus_no IN ('KA-5000', 'KA-5002')
      ORDER BY bus_no
    `);

    console.log('\n' + '='.repeat(60));
    console.log('📍 LIVE LOCATIONS:');
    console.log('='.repeat(60));

    locations.forEach(loc => {
      console.log(`\n🚌 ${loc.bus_no}`);
      console.log(`   📍 Lat: ${loc.latitude}, Lng: ${loc.longitude}`);
      console.log(`   👥 Crowd: ${loc.crowd_level}%`);
      console.log(`   🛑 Next Stop: ${loc.next_stop}`);
      console.log(`   🕐 Updated: ${new Date(loc.updated_at).toLocaleString()}`);
    });

    console.log('\n' + '='.repeat(60));
    console.log('✅ SETUP COMPLETE!');
    console.log('='.repeat(60));
    console.log('\n📱 Driver apps should auto-start location sharing');
    console.log('👥 Users can now track buses in real-time\n');

    await connection.end();

  } catch (error) {
    console.error('❌ ERROR:', error.message);
    await connection.end();
    process.exit(1);
  }
}

assignDrivers();
