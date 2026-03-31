const express = require('express');
const router = express.Router();
const pool = require('../config/database');

async function executeBusUpdateWithTimestamp(connection, setSqlWithoutTimestamp, params, busId) {
  try {
    await connection.execute(
      `UPDATE buses SET ${setSqlWithoutTimestamp}, last_updated = NOW() WHERE id = ?`,
      [...params, busId]
    );
    return;
  } catch (error) {
    if (error.code !== 'ER_BAD_FIELD_ERROR') throw error;
  }

  try {
    await connection.execute(
      `UPDATE buses SET ${setSqlWithoutTimestamp}, updated_at = NOW() WHERE id = ?`,
      [...params, busId]
    );
    return;
  } catch (error) {
    if (error.code !== 'ER_BAD_FIELD_ERROR') throw error;
  }

  await connection.execute(
    `UPDATE buses SET ${setSqlWithoutTimestamp} WHERE id = ?`,
    [...params, busId]
  );
}

// Update bus location (Driver sends GPS coordinates every 5 seconds)
router.post('/update-location', async (req, res) => {
  try {
    const tripId = req.body.tripId ?? req.body.assignmentId ?? null;
    const busNumber = (req.body.busNumber || req.body.bus_no || req.body.number_plate || '').toString().trim();
    const scheduleId = req.body.schedule_id || req.body.scheduleId || null;
    const latitude = req.body.latitude;
    const longitude = req.body.longitude;
    const speed = req.body.speed;
    const accuracy = req.body.accuracy;

    if ((!busNumber && !scheduleId) || latitude === undefined || longitude === undefined) {
      return res.status(400).json({ error: 'Missing required fields' });
    }

    const connection = await pool.getConnection();

    let busRows = [];

    if (busNumber) {
      [busRows] = await connection.execute(
        `SELECT id, bus_number, number_plate FROM buses
         WHERE UPPER(COALESCE(bus_number, '')) = UPPER(?)
            OR UPPER(COALESCE(number_plate, '')) = UPPER(?)
         LIMIT 1`,
        [busNumber, busNumber]
      );
    }

    // Fallback: resolve bus via schedule_id from driver_assignments
    if (busRows.length === 0 && scheduleId) {
      [busRows] = await connection.execute(
        `SELECT b.id, b.bus_number, b.number_plate
         FROM buses b
         JOIN driver_assignments da ON da.bus_id = b.id
         WHERE da.schedule_id = ? AND da.status IN ('ASSIGNED','IN_PROGRESS')
         ORDER BY da.id DESC LIMIT 1`,
        [scheduleId]
      );
    }

    // Second fallback via schedules table
    if (busRows.length === 0 && scheduleId) {
      [busRows] = await connection.execute(
        `SELECT b.id, b.bus_number, b.number_plate
         FROM buses b JOIN schedules s ON s.bus_id = b.id
         WHERE s.id = ? LIMIT 1`,
        [scheduleId]
      );
    }

    if (busRows.length === 0) {
      connection.release();
      return res.status(404).json({ error: 'Bus not found for bus number/plate or schedule_id' });
    }

    const bus = busRows[0];

    // Keep optional history insert best-effort (legacy tables may differ)
    try {
      await connection.execute(
        `INSERT INTO bus_locations (trip_id, bus_number, latitude, longitude, speed, accuracy, timestamp)
         VALUES (?, ?, ?, ?, ?, ?, NOW())`,
        [tripId || 0, bus.bus_number || bus.number_plate || busNumber, latitude, longitude, speed || 0, accuracy || 0]
      );
    } catch (_) {}

    // Update canonical live coordinates on buses table
    await executeBusUpdateWithTimestamp(
      connection,
      'current_lat = ?, current_lng = ?',
      [latitude, longitude],
      bus.id
    );

    // Best-effort update active_trips live coordinates
    try {
      await connection.execute(
        `UPDATE active_trips
         SET current_lat = ?, current_lng = ?, last_location_update = NOW()
         WHERE bus_id = ? AND status = 'STARTED'`,
        [latitude, longitude, bus.id]
      );
    } catch (_) {}

    // Best-effort update trips table for legacy consumers
    if (tripId) {
      try {
        await connection.execute(
          `UPDATE trips
           SET current_latitude = ?, current_longitude = ?, last_location_update = NOW()
           WHERE id = ? AND status = 'running'`,
          [latitude, longitude, tripId]
        );
      } catch (_) {}
    }

    connection.release();

    res.json({
      success: true,
      message: 'Location updated successfully',
      data: {
        tripId,
        busNumber: bus.bus_number || busNumber,
        numberPlate: bus.number_plate,
        busId: bus.id,
        latitude,
        longitude,
        timestamp: new Date().toISOString()
      }
    });
  } catch (error) {
    console.error('Update location error:', error);
    res.status(500).json({ error: 'Failed to update location' });
  }
});

// Get live bus location by bus number
router.get('/live-location/:busNumber', async (req, res) => {
  try {
    const { busNumber } = req.params;

    if (!busNumber) {
      return res.status(400).json({ error: 'Bus number is required' });
    }

    const connection = await pool.getConnection();

    // Prefer canonical buses/active_trips live data
    // Support partial match: "5001" matches "KA-5001"
    const [rows] = await connection.execute(
      `SELECT b.id as busId,
              at.id as tripId,
              b.bus_number,
              b.number_plate,
              b.bus_type,
              b.current_lat as latitude,
              b.current_lng as longitude,
              COALESCE(at.crowd_level, b.crowd_level, 0) as crowd_level,
              at.next_stop,
              COALESCE(at.status, 'ACTIVE') as status,
              at.last_location_update as last_location_update,
              u.full_name as driver_name
       FROM buses b
       LEFT JOIN active_trips at ON at.bus_id = b.id AND at.status = 'STARTED'
       LEFT JOIN users u ON u.id = at.driver_id
       WHERE UPPER(COALESCE(b.bus_number, '')) = UPPER(?)
          OR UPPER(COALESCE(b.number_plate, '')) = UPPER(?)
          OR UPPER(COALESCE(b.bus_number, '')) LIKE CONCAT('%', UPPER(?), '%')
          OR UPPER(COALESCE(b.number_plate, '')) LIKE CONCAT('%', UPPER(?), '%')
       ORDER BY (UPPER(COALESCE(b.bus_number,'')) = UPPER(?)) DESC
       LIMIT 1`,
      [busNumber, busNumber, busNumber, busNumber, busNumber]
    );

    connection.release();

    if (rows.length === 0) {
      return res.status(404).json({ error: 'Bus not found or not in service' });
    }

    res.json({
      success: true,
      data: rows[0]
    });
  } catch (error) {
    console.error('Get live location error:', error);
    res.status(500).json({ error: 'Failed to fetch location' });
  }
});

// Backward-compatible aliases used by frontend
router.post('/updateLocation', async (req, res) => {
  req.url = '/update-location';
  return router.handle(req, res);
});

router.get('/trackBus/:busNumber', async (req, res) => {
  req.url = `/live-location/${req.params.busNumber}`;
  return router.handle(req, res);
});

// Update live status (crowd level / next stop) by bus number or number plate
router.post('/updateStatus', async (req, res) => {
  try {
    const busNo = (req.body.bus_no || req.body.busNumber || req.body.number_plate || '')
      .toString()
      .trim();
    const crowdLevel = req.body.crowd_level;
    const nextStop = req.body.next_stop;

    if (!busNo) {
      return res.status(400).json({ success: false, error: 'bus_no is required' });
    }

    const connection = await pool.getConnection();

    const [busRows] = await connection.execute(
      `SELECT id FROM buses
       WHERE UPPER(COALESCE(bus_number, '')) = UPPER(?)
          OR UPPER(COALESCE(number_plate, '')) = UPPER(?)
       LIMIT 1`,
      [busNo, busNo]
    );

    if (busRows.length === 0) {
      connection.release();
      return res.status(404).json({ success: false, error: 'Bus not found' });
    }

    const busId = busRows[0].id;
    const updates = [];
    const params = [];

    if (crowdLevel !== undefined && crowdLevel !== null && `${crowdLevel}`.trim() !== '') {
      updates.push('crowd_level = ?');
      params.push(crowdLevel);
    }

    if (nextStop !== undefined && nextStop !== null) {
      updates.push('next_stop = ?');
      params.push(`${nextStop}`.trim());
    }

    const busSetSql = updates.length > 0 ? updates.join(', ') : 'id = id';
    await executeBusUpdateWithTimestamp(connection, busSetSql, params, busId);

    try {
      const activeUpdates = [];
      const activeParams = [];

      if (crowdLevel !== undefined && crowdLevel !== null && `${crowdLevel}`.trim() !== '') {
        activeUpdates.push('crowd_level = ?');
        activeParams.push(crowdLevel);
      }

      if (nextStop !== undefined && nextStop !== null) {
        activeUpdates.push('next_stop = ?');
        activeParams.push(`${nextStop}`.trim());
      }

      activeUpdates.push('last_location_update = NOW()');

      await connection.execute(
        `UPDATE active_trips SET ${activeUpdates.join(', ')} WHERE bus_id = ? AND status = 'STARTED'`,
        [...activeParams, busId]
      );
    } catch (_) {}

    connection.release();

    return res.json({
      success: true,
      message: 'Bus status updated successfully',
      data: { busId, busNo, crowd_level: crowdLevel, next_stop: nextStop ?? null },
    });
  } catch (error) {
    console.error('Update status error:', error);
    return res.status(500).json({ success: false, error: 'Failed to update status' });
  }
});

// Update live passenger count by bus number or number plate
router.post('/updatePassengers', async (req, res) => {
  try {
    const busNo = (req.body.bus_no || req.body.busNumber || req.body.number_plate || '')
      .toString()
      .trim();
    const passengerCount = Number(req.body.passenger_count ?? req.body.passengerCount);

    if (!busNo) {
      return res.status(400).json({ success: false, error: 'bus_no is required' });
    }

    if (!Number.isFinite(passengerCount) || passengerCount < 0) {
      return res.status(400).json({ success: false, error: 'passenger_count must be a non-negative number' });
    }

    const connection = await pool.getConnection();

    const [busRows] = await connection.execute(
      `SELECT id FROM buses
       WHERE UPPER(COALESCE(bus_number, '')) = UPPER(?)
          OR UPPER(COALESCE(number_plate, '')) = UPPER(?)
       LIMIT 1`,
      [busNo, busNo]
    );

    if (busRows.length === 0) {
      connection.release();
      return res.status(404).json({ success: false, error: 'Bus not found' });
    }

    const busId = busRows[0].id;

    try {
      await executeBusUpdateWithTimestamp(
        connection,
        'passenger_count = ?',
        [passengerCount],
        busId
      );
    } catch (_) {
      // Backward compatibility for schemas without passenger_count.
      await executeBusUpdateWithTimestamp(connection, 'id = id', [], busId);
    }

    try {
      await connection.execute(
        `UPDATE active_trips
         SET passenger_count = ?, last_location_update = NOW()
         WHERE bus_id = ? AND status = 'STARTED'`,
        [passengerCount, busId]
      );
    } catch (_) {
      try {
        await connection.execute(
          `UPDATE active_trips
           SET last_location_update = NOW()
           WHERE bus_id = ? AND status = 'STARTED'`,
          [busId]
        );
      } catch (_) {}
    }

    connection.release();

    return res.json({
      success: true,
      message: 'Passenger count updated successfully',
      data: { busId, busNo, passenger_count: passengerCount },
    });
  } catch (error) {
    console.error('Update passengers error:', error);
    return res.status(500).json({ success: false, error: 'Failed to update passengers' });
  }
});

// Update crowd level
router.post('/update-crowd-level', async (req, res) => {
  try {
    const { tripId, crowdLevel } = req.body;

    if (!tripId || !crowdLevel) {
      return res.status(400).json({ error: 'Trip ID and crowd level are required' });
    }

    const validLevels = ['Low', 'Medium', 'High'];
    if (!validLevels.includes(crowdLevel)) {
      return res.status(400).json({ error: 'Invalid crowd level' });
    }

    const connection = await pool.getConnection();

    await connection.execute(
      `UPDATE trips SET crowd_level = ?, updated_at = NOW() WHERE id = ?`,
      [crowdLevel, tripId]
    );

    connection.release();

    res.json({
      success: true,
      message: 'Crowd level updated successfully',
      data: { tripId, crowdLevel }
    });
  } catch (error) {
    console.error('Update crowd level error:', error);
    res.status(500).json({ error: 'Failed to update crowd level' });
  }
});

// Update next stop
router.post('/update-next-stop', async (req, res) => {
  try {
    const { tripId, nextStop } = req.body;

    if (!tripId || !nextStop) {
      return res.status(400).json({ error: 'Trip ID and next stop are required' });
    }

    const connection = await pool.getConnection();

    await connection.execute(
      `UPDATE trips SET next_stop = ?, updated_at = NOW() WHERE id = ?`,
      [nextStop, tripId]
    );

    connection.release();

    res.json({
      success: true,
      message: 'Next stop updated successfully',
      data: { tripId, nextStop }
    });
  } catch (error) {
    console.error('Update next stop error:', error);
    res.status(500).json({ error: 'Failed to update next stop' });
  }
});

// Start trip
router.post('/start-trip', async (req, res) => {
  try {
    const { tripId } = req.body;

    if (!tripId) {
      return res.status(400).json({ error: 'Trip ID is required' });
    }

    const connection = await pool.getConnection();

    await connection.execute(
      `UPDATE trips SET status = 'running', started_at = NOW(), updated_at = NOW() WHERE id = ?`,
      [tripId]
    );

    connection.release();

    res.json({
      success: true,
      message: 'Trip started successfully',
      data: { tripId, status: 'running' }
    });
  } catch (error) {
    console.error('Start trip error:', error);
    res.status(500).json({ error: 'Failed to start trip' });
  }
});

// End trip
router.post('/end-trip', async (req, res) => {
  try {
    const { tripId } = req.body;

    if (!tripId) {
      return res.status(400).json({ error: 'Trip ID is required' });
    }

    const connection = await pool.getConnection();

    await connection.execute(
      `UPDATE trips SET status = 'completed', ended_at = NOW(), updated_at = NOW() WHERE id = ?`,
      [tripId]
    );

    connection.release();

    res.json({
      success: true,
      message: 'Trip ended successfully',
      data: { tripId, status: 'completed' }
    });
  } catch (error) {
    console.error('End trip error:', error);
    res.status(500).json({ error: 'Failed to end trip' });
  }
});

// Get location history for a trip
router.get('/location-history/:tripId', async (req, res) => {
  try {
    const { tripId } = req.params;

    if (!tripId) {
      return res.status(400).json({ error: 'Trip ID is required' });
    }

    const connection = await pool.getConnection();

    const [rows] = await connection.execute(
      `SELECT id, trip_id, bus_number, latitude, longitude, speed, accuracy, timestamp
       FROM bus_locations
       WHERE trip_id = ?
       ORDER BY timestamp DESC
       LIMIT 100`,
      [tripId]
    );

    connection.release();

    res.json({
      success: true,
      data: rows
    });
  } catch (error) {
    console.error('Get location history error:', error);
    res.status(500).json({ error: 'Failed to fetch location history' });
  }
});

module.exports = router;
