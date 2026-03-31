const db = require('../config/database');

function normalize(value) {
  return (value || '').toString().trim().toUpperCase();
}

function ka(num) {
  const n = Number(num);
  if (!Number.isFinite(n)) return null;
  return `KA-${n}`;
}

(async () => {
  const [drivers] = await db.query(
    "SELECT id, username FROM users WHERE LOWER(role) = 'driver' OR role = 'DRIVER'"
  );

  const driverByName = new Map(drivers.map(d => [String(d.username || '').toLowerCase(), d]));

  const special = [
    { username: 'driver1', plate: 'KA-5000' },
    { username: 'driver2', plate: 'KA-5002' },
  ];

  for (const s of special) {
    const d = driverByName.get(s.username);
    if (!d) continue;
    await db.query(
      "UPDATE buses SET number_plate = ? WHERE driver_id = ?",
      [s.plate, d.id]
    );
    console.log(`mapped ${s.username} -> ${s.plate}`);
  }

  const [assigned] = await db.query(
    "SELECT id, bus_number, number_plate, driver_id FROM buses WHERE driver_id IS NOT NULL"
  );

  let fixed = 0;
  for (const bus of assigned) {
    if (normalize(bus.number_plate)) continue;

    let candidate = normalize(bus.bus_number);
    if (!candidate) {
      candidate = ka(5000 + Number(bus.id || 0));
    }

    if (!candidate) {
      candidate = ka(9000 + Number(bus.id || 0));
    }

    const [exists] = await db.query(
      "SELECT id FROM buses WHERE number_plate = ? AND id <> ? LIMIT 1",
      [candidate, bus.id]
    );

    const finalPlate = exists.length > 0 ? ka(9000 + Number(bus.id || 0)) : candidate;

    await db.query("UPDATE buses SET number_plate = ? WHERE id = ?", [finalPlate, bus.id]);
    fixed += 1;
  }

  const [missing] = await db.query(
    "SELECT COUNT(*) AS cnt FROM buses WHERE driver_id IS NOT NULL AND (number_plate IS NULL OR TRIM(number_plate) = '')"
  );

  console.log('fixed_missing_plates=', fixed);
  console.log('remaining_missing_assigned=', missing[0].cnt);
  process.exit(0);
})().catch((err) => {
  console.error('backfill failed:', err);
  process.exit(1);
});
