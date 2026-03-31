const db = require('../config/database');

function todayDate() {
  const d = new Date();
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

(async () => {
  const [driverRows] = await db.query("SELECT id, username, depot_id FROM users WHERE LOWER(username)='driver1' LIMIT 1");
  if (driverRows.length === 0) throw new Error('driver1 not found');
  const driver = driverRows[0];

  const [busRows] = await db.query("SELECT id, bus_number, number_plate, route_id, depot_id, driver_id FROM buses WHERE UPPER(COALESCE(bus_number,''))='KA-5001' OR UPPER(COALESCE(number_plate,''))='KA-5001' LIMIT 1");
  if (busRows.length === 0) throw new Error('KA-5001 bus not found');
  const bus = busRows[0];

  await db.query("UPDATE buses SET driver_id=?, number_plate='KA-5001', bus_number='KA-5001' WHERE id=?", [driver.id, bus.id]);

  const [scheduleRows] = await db.query(
    "SELECT id, route_id, depot_id, departure_time FROM schedules WHERE bus_id=? AND is_active=1 ORDER BY departure_time ASC, id ASC LIMIT 1",
    [bus.id]
  );

  if (scheduleRows.length > 0) {
    const schedule = scheduleRows[0];
    await db.query("UPDATE schedules SET driver_id=?, depot_id=COALESCE(depot_id, ?) WHERE id=?", [driver.id, bus.depot_id || driver.depot_id || null, schedule.id]);

    const assignedDate = todayDate();
    const [existing] = await db.query(
      "SELECT id FROM driver_assignments WHERE driver_id=? AND schedule_id=? AND DATE(assigned_date)=? LIMIT 1",
      [driver.id, schedule.id, assignedDate]
    );

    if (existing.length > 0) {
      await db.query(
        "UPDATE driver_assignments SET bus_id=?, route_id=?, depot_id=?, status='ASSIGNED' WHERE id=?",
        [bus.id, schedule.route_id || bus.route_id || null, bus.depot_id || driver.depot_id || null, existing[0].id]
      );
    } else {
      await db.query(
        `INSERT INTO driver_assignments (driver_id, schedule_id, bus_id, route_id, depot_id, assigned_date, status)
         VALUES (?, ?, ?, ?, ?, ?, 'ASSIGNED')`,
        [driver.id, schedule.id, bus.id, schedule.route_id || bus.route_id || null, bus.depot_id || driver.depot_id || null, assignedDate]
      );
    }
  }

  const [verify] = await db.query(
    `SELECT da.id, da.driver_id, da.schedule_id, da.bus_id, da.assigned_date, da.status,
            b.bus_number, b.number_plate, s.departure_time
     FROM driver_assignments da
     LEFT JOIN buses b ON da.bus_id = b.id
     LEFT JOIN schedules s ON da.schedule_id = s.id
     WHERE da.driver_id = ?
     ORDER BY da.assigned_date DESC, da.id DESC
     LIMIT 5`,
    [driver.id]
  );

  console.log(JSON.stringify({
    message: 'driver1 mapped to KA-5001 and today assignment ensured',
    driver1Id: driver.id,
    busId: bus.id,
    latestAssignments: verify
  }, null, 2));

  process.exit(0);
})().catch(err => {
  console.error('fix failed:', err);
  process.exit(1);
});
