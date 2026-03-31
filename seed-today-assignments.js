/**
 * Seeds driver_assignments for TODAY based on existing active schedules.
 * Safe to re-run – uses INSERT IGNORE to avoid duplicates.
 */
const db = require('./config/database');

async function seedToday() {
  const today = new Date().toISOString().slice(0, 10);
  console.log(`\nSeeding driver_assignments for ${today}...\n`);

  try {
    // Get all active schedules that have both a driver and a bus
    const [schedules] = await db.query(`
      SELECT s.id AS schedule_id, s.driver_id, s.bus_id, s.depot_id
      FROM schedules s
      WHERE s.is_active = 1
        AND s.driver_id IS NOT NULL
        AND s.bus_id IS NOT NULL
    `);

    if (schedules.length === 0) {
      console.log('No active schedules with driver+bus found.');
      process.exit(0);
    }

    console.log(`Found ${schedules.length} active schedule(s). Inserting for today...`);

    let inserted = 0;
    let skipped = 0;

    for (const s of schedules) {
      // Check if already exists for today
      const [existing] = await db.query(
        'SELECT id FROM driver_assignments WHERE schedule_id = ? AND DATE(assigned_date) = ?',
        [s.schedule_id, today]
      );

      if (existing.length > 0) {
        skipped++;
        continue;
      }

      await db.query(
        `INSERT INTO driver_assignments (driver_id, schedule_id, bus_id, depot_id, assigned_date, status)
         VALUES (?, ?, ?, ?, ?, 'ASSIGNED')`,
        [s.driver_id, s.schedule_id, s.bus_id, s.depot_id, today]
      );
      inserted++;
    }

    console.log(`✅ Inserted: ${inserted}, Skipped (already exist): ${skipped}`);
    console.log(`\nDrivers can now start trips for today (${today}).`);
    process.exit(0);
  } catch (err) {
    console.error('❌ Error:', err.message);
    process.exit(1);
  }
}

seedToday();
