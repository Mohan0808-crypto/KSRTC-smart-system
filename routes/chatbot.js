const express = require('express');
const router = express.Router();
const { auth } = require('../middleware/auth');
const db = require('../config/database');

const chatHistory = new Map();

function normalizeText(value) {
  return (value || '').toString().trim();
}

function normalizeLower(value) {
  return normalizeText(value).toLowerCase();
}

function escapeLike(value) {
  return value.replace(/[%_]/g, '');
}

function addHistory(userId, userMessage, botResponse, intent) {
  const key = String(userId);
  if (!chatHistory.has(key)) {
    chatHistory.set(key, []);
  }
  const items = chatHistory.get(key);
  items.push({
    user_message: userMessage,
    bot_response: botResponse,
    intent,
    created_at: new Date().toISOString(),
  });
  if (items.length > 30) {
    items.splice(0, items.length - 30);
  }
}

function detectIntent(message) {
  const lower = normalizeLower(message);

  const score = {
    HELP: 0,
    COMPLAINT: 0,
    TRACKING: 0,
    FARE_INQUIRY: 0,
    NEXT_BUS: 0,
  };

  if (/\bhelp\b|what can you do|commands?|options?|guide/i.test(lower)) score.HELP += 5;

  if (/\bcomplaint\b|issue|problem|dirty|late|delay|rude|bad service|not clean|driver behavior|report/i.test(lower)) {
    score.COMPLAINT += 4;
  }

  if (/\btrack\b|trak|tracking|location|locat|where is|where's|current bus|live bus|number plate|plate/i.test(lower)) {
    score.TRACKING += 4;
  }

  if (/\bfare\b|price|cost|ticket amount|how much|ticket rate|charges?/i.test(lower)) {
    score.FARE_INQUIRY += 4;
  }

  if (/\bnext\b|\bbus\b|schedule|time|departure|arrival|when is|available bus|timings?/i.test(lower)) {
    score.NEXT_BUS += 3;
  }

  if (/from\s+.+\s+to\s+.+/i.test(lower)) {
    score.FARE_INQUIRY += 2;
    score.NEXT_BUS += 1;
  }

  if (/\bto\s+\w+/i.test(lower) && /(next|bus|when|schedule|arrival|departure)/i.test(lower)) {
    score.NEXT_BUS += 2;
  }

  const best = Object.entries(score).sort((a, b) => b[1] - a[1])[0];
  if (best && best[1] > 0) {
    return best[0];
  }

  return 'GENERAL';
}

function extractBusNumber(message) {
  const raw = normalizeText(message).toUpperCase();
  const compactPattern = /[A-Z]{2}\d{2}[A-Z]{1,2}\d{3,4}/;
  const prettyPattern = /[A-Z]{2}[\s-]?\d{2}[\s-]?[A-Z]{1,2}[\s-]?\d{3,4}/;
  const match = raw.match(prettyPattern) || raw.match(compactPattern);
  if (!match) return null;
  const cleaned = match[0].replace(/\s+/g, '-').replace(/--+/g, '-');
  return cleaned.includes('-') ? cleaned : cleaned.replace(/^([A-Z]{2})(\d{2})([A-Z]{1,2})(\d{3,4})$/, '$1-$2-$3-$4');
}

function extractAfterKeyword(message, keyword) {
  const lower = normalizeLower(message);
  const idx = lower.indexOf(`${keyword} `);
  if (idx === -1) return null;
  const slice = message.substring(idx + keyword.length + 1).trim();
  if (!slice) return null;
  const cleaned = slice.replace(/[?.!,]+$/g, '').trim();
  return cleaned || null;
}

function extractFareLocations(message) {
  const text = normalizeText(message);
  const match = text.match(/from\s+(.+?)\s+to\s+(.+)/i);
  if (match) {
    return {
      origin: match[1].trim(),
      destination: match[2].trim().replace(/[?.!,]+$/g, ''),
    };
  }

  const toOnly = text.match(/to\s+(.+)/i);
  if (toOnly) {
    return {
      origin: null,
      destination: toOnly[1].trim().replace(/[?.!,]+$/g, ''),
    };
  }

  return { origin: null, destination: null };
}

function extractDestinationQuery(message) {
  const text = normalizeText(message);

  const toMatch = text.match(/\bto\s+(.+?)(?:\?|\.|,|$)/i);
  if (toMatch && toMatch[1]) {
    return toMatch[1].trim();
  }

  const forMatch = text.match(/\bfor\s+(.+?)(?:\?|\.|,|$)/i);
  if (forMatch && forMatch[1] && /(bus|schedule|timing|next)/i.test(text)) {
    return forMatch[1].trim();
  }

  return null;
}

function looksLikeGreeting(message) {
  const lower = normalizeLower(message);
  return /^(hi|hello|hey|hii|good morning|good afternoon|good evening)$/i.test(lower);
}

function looksLikeThanks(message) {
  const lower = normalizeLower(message);
  return /\b(thanks|thank you|thx)\b/i.test(lower);
}

async function buildGeneralResponse(message) {
  if (looksLikeGreeting(message)) {
    return {
      message: '👋 Hello! Ask me about next buses, fares, tracking, or complaints. Example: "next bus to Mysore".',
      buses: [],
      routes: [],
    };
  }

  if (looksLikeThanks(message)) {
    return {
      message: 'You’re welcome! I can also help with next bus timings, fare estimates, live bus tracking, and complaint registration.',
      buses: [],
      routes: [],
    };
  }

  const possibleDestination = extractDestinationQuery(message);
  if (possibleDestination) {
    const rows = await getNextBuses(possibleDestination);
    if (rows.length > 0) {
      const summary = rows
        .map((row) => {
          const dep = (row.departure_time || '').toString().slice(0, 5) || '--:--';
          const bus = row.bus_number || row.number_plate || 'Bus';
          return `• ${dep} ${row.origin || 'N/A'} → ${row.destination || 'N/A'} (${bus})`;
        })
        .join('\n');

      return {
        message: `I found buses related to "${possibleDestination}":\n${summary}`,
        buses: rows,
        routes: [],
      };
    }
  }

  return {
    message:
      'I understood your question, but I need a bit more detail. You can ask:\n• "next bus to Mysore"\n• "fare from Bangalore to Mysore"\n• "track KA-01-AB-2024"\n• "complaint bus was late"',
    buses: [],
    routes: [],
  };
}

function estimateFare(distanceKm) {
  const km = Number(distanceKm || 0);
  if (Number.isNaN(km) || km <= 0) return null;
  const amount = Math.max(10, Math.round((8 + km * 2.5) * 2) / 2);
  return amount;
}

function makeHelpMessage() {
  return [
    '👋 I can help with live KSRTC info:',
    '• Next buses for a destination',
    '• Fare estimates from route distance',
    '• Bus/number-plate tracking guidance',
    '• Complaint registration',
    '',
    'Try:',
    '• "next bus to Mysore"',
    '• "fare from Bangalore to Mysore"',
    '• "track KA-01-AB-2024"',
    '• "complaint bus was very late"',
  ].join('\n');
}

async function getNextBuses(destinationQuery) {
  const hasDestination = Boolean(destinationQuery);
  const params = [];
  let where = 'WHERE s.is_active = 1';

  if (hasDestination) {
    const q = `%${escapeLike(destinationQuery.toLowerCase())}%`;
    where += ' AND (LOWER(r.origin) LIKE ? OR LOWER(r.destination) LIKE ? OR LOWER(r.route_name) LIKE ?)';
    params.push(q, q, q);
  }

  const [rows] = await db.query(
    `SELECT s.id as schedule_id,
            s.departure_time,
            s.arrival_time,
            r.route_name,
            r.origin,
            r.destination,
            r.distance,
            b.bus_number,
            b.number_plate
     FROM schedules s
     LEFT JOIN routes r ON s.route_id = r.id
     LEFT JOIN buses b ON s.bus_id = b.id
     ${where}
     ORDER BY
       CASE WHEN s.departure_time >= CURTIME() THEN 0 ELSE 1 END,
       s.departure_time ASC
     LIMIT 6`,
    params
  );

  return rows || [];
}

async function getFareDetails(origin, destination) {
  const params = [];
  let where = 'WHERE 1=1';

  if (origin) {
    where += ' AND LOWER(r.origin) LIKE ?';
    params.push(`%${escapeLike(origin.toLowerCase())}%`);
  }
  if (destination) {
    where += ' AND LOWER(r.destination) LIKE ?';
    params.push(`%${escapeLike(destination.toLowerCase())}%`);
  }

  const [rows] = await db.query(
    `SELECT r.id, r.route_id, r.route_name, r.origin, r.destination, r.distance, r.estimated_duration
     FROM routes r
     ${where}
     ORDER BY r.distance ASC
     LIMIT 5`,
    params
  );

  return (rows || []).map((row) => ({
    ...row,
    estimated_fare: estimateFare(row.distance),
  }));
}

async function getTrackingDetails(busNo) {
  if (!busNo) return null;

  const compact = busNo.replace(/-/g, '').toUpperCase();
  const likeQuery = `%${compact}%`;
  const [rows] = await db.query(
    `SELECT b.id, b.bus_number, b.number_plate, b.current_lat, b.current_lng, b.status,
            r.route_name, r.origin, r.destination
     FROM buses b
     LEFT JOIN routes r ON b.route_id = r.id
     WHERE REPLACE(UPPER(COALESCE(b.bus_number, '')), '-', '') LIKE ?
        OR REPLACE(UPPER(COALESCE(b.number_plate, '')), '-', '') LIKE ?
     LIMIT 1`,
    [likeQuery, likeQuery]
  );

  return rows && rows.length > 0 ? rows[0] : null;
}

router.post('/message', auth, async (req, res) => {
  try {
    const message = normalizeText(req.body?.message);
    if (!message) {
      return res.status(400).json({
        success: false,
        error: 'Message is required',
      });
    }

    const intent = detectIntent(message);

    if (intent === 'HELP') {
      const responseText = makeHelpMessage();
      addHistory(req.user.id, message, responseText, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: responseText,
          buses: [],
          routes: [],
        },
      });
    }

    if (intent === 'FARE_INQUIRY') {
      const { origin, destination } = extractFareLocations(message);

      if (!destination && !origin) {
        const responseText =
          'Please share destination or both origin and destination. Example: "fare from Bangalore to Mysore".';
        addHistory(req.user.id, message, responseText, intent);
        return res.json({
          success: true,
          data: {
            intent,
            message: responseText,
            buses: [],
            routes: [],
          },
        });
      }

      const routes = await getFareDetails(origin, destination);
      if (routes.length === 0) {
        const responseText = 'No matching routes found for fare query.';
        addHistory(req.user.id, message, responseText, intent);
        return res.json({
          success: true,
          data: {
            intent,
            message: responseText,
            buses: [],
            routes: [],
          },
        });
      }

      const fareLines = routes.map((route) => {
        const fare = route.estimated_fare != null ? `₹${route.estimated_fare}` : 'N/A';
        return `• ${route.origin} → ${route.destination} (${route.distance ?? 'N/A'} km) ≈ ${fare}`;
      });
      const responseText = `Estimated fares:\n${fareLines.join('\n')}\n\nNote: Final fare can vary by service type and policy.`;

      addHistory(req.user.id, message, responseText, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: responseText,
          buses: [],
          routes,
        },
      });
    }

    if (intent === 'TRACKING') {
      const busNo = extractBusNumber(message) || extractAfterKeyword(message, 'track');
      const tracking = await getTrackingDetails(busNo);

      if (!busNo) {
        const responseText =
          'Please share bus number or number plate. Example: "track KA-01-AB-2024".';
        addHistory(req.user.id, message, responseText, intent);
        return res.json({
          success: true,
          data: {
            intent,
            message: responseText,
            buses: [],
            routes: [],
          },
        });
      }

      if (!tracking) {
        const responseText = `I couldn't find bus ${busNo}. Please verify the bus number and try again.`;
        addHistory(req.user.id, message, responseText, intent);
        return res.json({
          success: true,
          data: {
            intent,
            message: responseText,
            buses: [],
            routes: [],
          },
        });
      }

      const hasCoordinates = tracking.current_lat != null && tracking.current_lng != null;
      const responseText = hasCoordinates
        ? `🚌 ${tracking.bus_number || tracking.number_plate} is on ${tracking.origin || 'N/A'} → ${tracking.destination || 'N/A'}\n📍 Last location: ${Number(tracking.current_lat).toFixed(5)}, ${Number(tracking.current_lng).toFixed(5)}\nStatus: ${tracking.status || 'AVAILABLE'}`
        : `🚌 ${tracking.bus_number || tracking.number_plate} is found, but current GPS is unavailable. Please use Track Live Route for real-time updates.`;

      addHistory(req.user.id, message, responseText, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: responseText,
          buses: [tracking],
          routes: [],
          bus: tracking,
        },
      });
    }

    if (intent === 'COMPLAINT') {
      const feedbackText = message;
      const category = 'CHATBOT';

      let complaintId = null;
      try {
        let result = null;

        // Legacy schema used in existing routes/feedback.js
        try {
          const [legacyResult] = await db.query(
            `INSERT INTO feedback (user_id, username, category, rating, bus_number, route_id, feedback_text)
             VALUES (?, ?, ?, ?, ?, ?, ?)`,
            [
              req.user.id,
              req.user.username || 'user',
              category,
              3,
              null,
              null,
              feedbackText,
            ]
          );
          result = legacyResult;
        } catch (_) {}

        // Newer schema from schema.sql
        if (!result) {
          try {
            const [newSchemaResult] = await db.query(
              `INSERT INTO feedback (user_id, route_id, category, rating, comment, status)
               VALUES (?, ?, ?, ?, ?, 'PENDING')`,
              [req.user.id, null, category, 3, feedbackText]
            );
            result = newSchemaResult;
          } catch (_) {}
        }

        // Minimal fallback if columns differ
        if (!result) {
          const [minimalResult] = await db.query(
            `INSERT INTO feedback (user_id, category, rating, comment)
             VALUES (?, ?, ?, ?)`,
            [req.user.id, category, 3, feedbackText]
          );
          result = minimalResult;
        }

        if (result?.insertId) {
          complaintId = `CMPL-${result.insertId}`;
        }
      } catch (insertError) {
        console.warn('Chatbot complaint insert failed:', insertError.message);
      }

      const responseText = complaintId
        ? `Your complaint has been registered successfully. Reference: ${complaintId}. Our team will review it soon.`
        : 'I captured your complaint, but failed to generate a ticket right now. Please also submit via Feedback screen.';

      addHistory(req.user.id, message, responseText, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: responseText,
          buses: [],
          routes: [],
          complaintId,
        },
      });
    }

    if (intent === 'GENERAL') {
      const general = await buildGeneralResponse(message);
      addHistory(req.user.id, message, general.message, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: general.message,
          buses: general.buses,
          routes: general.routes,
        },
      });
    }

    const destination = extractDestinationQuery(message) || extractAfterKeyword(message, 'to');
    const rows = await getNextBuses(destination);

    if (!rows || rows.length === 0) {
      const responseText = 'No active schedules found right now. Please try again shortly.';
      addHistory(req.user.id, message, responseText, intent);
      return res.json({
        success: true,
        data: {
          intent,
          message: responseText,
          buses: [],
          routes: [],
        },
      });
    }

    const summary = rows
      .map((row) => {
        const dep = (row.departure_time || '').toString().slice(0, 5) || '--:--';
        const bus = row.bus_number || row.number_plate || 'Bus';
        return `• ${dep} ${row.origin || 'N/A'} → ${row.destination || 'N/A'} (${bus})`;
      })
      .join('\n');

    const responseText = destination
      ? `Here are upcoming buses matching "${destination}":\n${summary}`
      : `Here are upcoming buses:\n${summary}`;

    addHistory(req.user.id, message, responseText, intent);

    return res.json({
      success: true,
      data: {
        intent,
        message: responseText,
        buses: rows,
        routes: [],
      },
    });
  } catch (error) {
    console.error('Chatbot message error:', error);
    return res.status(500).json({
      success: false,
      error: 'Failed to process chatbot message',
    });
  }
});

router.get('/history', auth, async (_req, res) => {
  const key = String(_req.user.id);
  return res.json({
    success: true,
    history: chatHistory.get(key) || [],
  });
});

module.exports = router;
