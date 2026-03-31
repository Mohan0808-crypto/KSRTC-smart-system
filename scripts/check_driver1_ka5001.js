const db = require('../config/database');

(async () => {
  const [drivers] = await db.query("SELECT id, username, role, depot_id FROM users WHERE LOWER(COALESCE(role,''))='driver' ORDER BY id");
  const [bus] = await db.query("SELECT id, bus_number, number_plate, route_id, depot_id, driver_id FROM buses WHERE UPPER(COALESCE(bus_number,''))='KA-5001' OR UPPER(COALESCE(number_plate,''))='KA-5001' LIMIT 5");
  const [d1] = await db.query("SELECT id, username, depot_id FROM users WHERE LOWER(username)='driver1' LIMIT 1");

  let assignments = [];
  if (d1.length > 0) {
    const driverId = d1[0].id;
    const [rows] = await db.query(
      "SELECT id, driver_id, schedule_id, bus_id, assigned_date, status FROM driver_assignments WHERE driver_id=? ORDER BY assigned_date DESC, id DESC LIMIT 20",
      [driverId]
    );
    assignments = rows;
  }

  console.log(JSON.stringify({
    driver1: d1[0] || null,
    ka5001: bus,
    driver_count: drivers.length,
    driver1_assignments: assignments
  }, null, 2));
  process.exit(0);
})().catch(e => { console.error(e); process.exit(1); });
