# 🧪 QUICK TEST GUIDE - NEARBY STOPS & DEPOTS

## ⚡ Quick Start

### Prerequisites
- Backend server running: `node server.js`
- Flutter app compiled and running
- GPS location enabled on device
- Network connectivity

## 📍 Test Nearby Stops Feature

### Step 1: Open the App
1. Start flutter app
2. Login as regular user
3. Go to Home screen

### Step 2: Navigate to Nearby Stops
1. Look for menu or navigation
2. Find "Nearby Stops" option
3. Allow location permission when prompted

### Step 3: View Depots on Map
**Expected Results:**
- ✅ Map loads with blue marker at user location
- ✅ Orange markers appear for nearby depots
- ✅ Scroll down to see depot list
- ✅ Each depot shows distance (e.g., "23.0 km")

### Step 4: Test Harohalli & Kanakapura
**Locations:**
- Harohalli: 13.1050°N, 77.1450°E
- Kanakapura: 12.9200°N, 77.0467°E
- Distance between them: ~23 km

**What to verify:**
1. Both depots appear on map (orange markers)
2. Depot cards show distance values
3. Can scroll through depot list
4. Distance varies based on test location

### Step 5: View Depot Details
1. Tap on depot card or marker
2. Should show bottom sheet with:
   - Depot name ✅
   - Location ✅
   - **Distance from you** ✅
   - Number of buses ✅
   - Phone number ✅
   - "Show on Map" button
   - "Directions" button

### Step 6: Select & Tap on Depot
1. Tap "Show on Map" - map should center on depot
2. Tap "Directions" - should trigger directions
3. Back button closes the detail view

## 🗺️ Test from Different Locations

### Test Location 1: Bangalore
- Coordinates: 12.9716°N, 77.5946°E
- Expected nearby: All 5 Bangalore depots visible
- Harohalli distance: ~22-25 km
- Kanakapura distance: ~50-60 km

### Test Location 2: Near Kanakapura
- Coordinates: 12.92°N, 77.05°E
- Expected nearby:
  - Kanakapura: < 1 km ✅
  - Harohalli: ~23 km ✅
  - Maddur: ~29 km
  - Ramanagara: ~33 km

### Test Location 3: Near Harohalli
- Coordinates: 13.10°N, 77.14°E
- Expected nearby:
  - Harohalli: < 1 km ✅
  - Kanakapura: ~23 km ✅
  - Bidadi: ~20 km

## 🔧 Quick API Tests

### Test Nearby Depots API

```bash
# From backend directory
node test-nearby-depots-direct.js
```

Should show:
```
✅ All 15 depots with coordinates
✅ Harohalli found: 23.00 km away
✅ Kanakapura found: 0.36 km away
✅ SQL Haversine formula working
```

### Manual Curl Test
```bash
curl "http://localhost:3000/api/tracking/nearby/depots?lat=12.92&lng=77.05&radius=50" \
  -H "Authorization: Bearer <token>"
```

Expected response:
```json
{
  "success": true,
  "data": [
    {
      "id": 42,
      "depot_name": "Kanakapura Depot",
      "location": "Kanakapura",
      "latitude": 12.92,
      "longitude": 77.0467,
      "phone": "08058-222222",
      "distance": 0.36
    },
    {
      "id": 43,
      "depot_name": "Harohalli Depot",
      "location": "Harohalli",
      "latitude": 13.105,
      "longitude": 77.145,
      "phone": "08044-222222",
      "distance": 23.0
    }
  ]
}
```

## ✅ Verification Checklist

### Backend
- [ ] Database has all depot coordinates
- [ ] `add-depot-coordinates.js` script runs successfully
- [ ] `test-nearby-depots-direct.js` shows all 15 depots
- [ ] API returns distances correctly
- [ ] Harohalli coordinates: 13.1050, 77.1450
- [ ] Kanakapura coordinates: 12.9200, 77.0467

### Frontend
- [ ] Nearby Stops screen loads without errors
- [ ] Map displays with user marker (blue)
- [ ] Depot markers appear (orange)
- [ ] Depot list scrolls horizontally
- [ ] Distance shown in km format
- [ ] Tap on depot opens detail sheet
- [ ] Distance updates based on location

### Distance Calculation
- [ ] Harohalli to Kanakapura: 23 km
- [ ] Distances increase with radius
- [ ] No negative distances
- [ ] Decimal precision shows 1-2 places

## 🐛 Troubleshooting

### Issue: Depots not showing on map
**Solution:**
1. Check database has coordinates: 
   ```bash
   node -e "const db = require('./config/database'); (async () => { const [d] = await db.query('SELECT id, depot_name, latitude, longitude FROM depots WHERE id IN (42,43)'); console.table(d); process.exit(); })()"
   ```
2. Verify coordinates are not NaN or NULL
3. Restart backend server
4. Clear app cache and restart app

### Issue: Distance not showing
**Solution:**
1. Enable GPS on device
2. Allow location permission
3. Move device to different location to trigger refresh
4. Check user has location enabled

### Issue: API returns 401 error
**Solution:**
1. Verify authentication token is valid
2. Use test credentials:
   - Username: `admin_bangalore`
   - Password: `depot123`
3. Regenerate JWT token

### Issue: No depots in response
**Solution:**
1. Check radius parameter (should be 50+ for broader search)
2. Verify coordinates are within expected range:
   - Latitude: 11.8 to 13.1°N
   - Longitude: 76.5 to 78.1°E
3. Run direct database test to verify data

## 📊 Expected Distances

| From → To | Distance | Status |
|-----------|----------|--------|
| Bangalore → Harohalli | ~23 km | ✅ |
| Bangalore → Kanakapura | ~50 km | ✅ |
| Harohalli ↔ Kanakapura | ~23 km | ✅ |
| Kanakapura → Maddur | ~29 km | ✅ |
| Kanakapura → Ramanagara | ~34 km | ✅ |

## 🎯 Success Criteria

Feature is successful when:
1. ✅ Harohalli and Kanakapura appear on map
2. ✅ Distance shown when depot is selected
3. ✅ Distance varies based on user location
4. ✅ All 15 depots have valid coordinates
5. ✅ API responds in < 500ms
6. ✅ No crashes or error logs
7. ✅ UI displays cleanly on all screen sizes

## 📝 Notes for QA

- Test on multiple GPS locations
- Check both landscape and portrait orientations
- Verify with different zoom levels
- Test with offline/slow network
- Check memory usage with many markers
- Verify database consistency
