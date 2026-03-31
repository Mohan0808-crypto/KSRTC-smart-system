# Track Live Route Screen - Recent Updates

## Overview
Enhanced the Track Live Route screen to improve bus tracking with better identification, auto-navigation, and driver location support.

## Changes Made

### 1. **Bus Logo & Identification** ✅
- Updated marker display to use **Red bus marker** (instead of colored hues)
- Bus info window shows: **🚌 BusNumber • Route • 👤 Driver • 👥 Crowd Level**
- Number plate field is now **always populated** (falls back to bus_number if missing)
- Dropdown suggestions now show: **BUS_NUMBER (NUMBER_PLATE)** format

**File**: `lib/screens/user/track_live_route_screen.dart`
**Methods Updated**:
- `_updateMapMarker()` - Uses red marker for all buses
- `_loadAllActiveBuses()` - Ensures number_plate field is populated
- `_buildSuggestionsDropdown()` - Displays bus number and number plate

### 2. **Auto-Navigation to Distant Buses** ✅
- When user **searches or selects a bus**, map automatically **centers on that location** with zoom level 16
- Auto-selects first result if **exactly one match** found
- Smooth camera animation using `animateCamera()`
- Works for buses that are far away from current view

**Implementation**:
```dart
// Already implemented in _selectBus()
if (lat != 0.0 && lng != 0.0 && _mapController != null) {
  await _centerMapOnBus(lat, lng);
}
```

**Trigger Points**:
1. Dropdown selection (`_selectBus()`)
2. Suggested route button tap
3. Manual search (auto-selects if unique match)

### 3. **Bus Number Plate Display** ✅ FIXED
**Issue**: "KA-5008" not appearing in track a buses list

**Solution**: 
- Added fallback logic: If `number_plate` is empty/null, populate from `bus_number`
- Dropdown now displays both fields: `BUS_NUMBER (NUMBER_PLATE)`
- Search filter includes both fields (bus_number, number_plate, driver_name, route_name)

```dart
// Ensures number_plate is always available
for (var bus in buses) {
  if ((bus['number_plate'] == null || bus['number_plate'].toString().isEmpty)) {
    bus['number_plate'] = bus['bus_number'] ?? 'N/A';
  }
}
```

### 4. **Driver Location Tracking Support** ⚠️ Partial
**Status**: Infrastructure ready, requires API confirmation

**Current Implementation**:
- Driver sends GPS location when starting trip (`_startTrip()` in driver_dashboard.dart)
- Location params: `latitude`, `longitude`, `bus_id`
- Track live route loads from `/buses/active-with-location` endpoint
- Each bus includes driver info: driver_name, driver_phone, route_name

**To Enable Active Driver Tracking**:
1. Confirm `/buses/active-with-location` includes drivers' active trips
2. Ensure bus record includes driver's current_lat/current_lng when trip is active
3. Verify bus_id is linked to driver's active schedule

**API Expectations**:
```json
{
  "bus_id": "123",
  "bus_number": "KA-5008",
  "number_plate": "KA-05-DB-5008",
  "driver_name": "John Doe",
  "driver_phone": "9876543210",
  "current_lat": 12.9716,
  "current_lng": 77.5946,
  "route_name": "Route-101",
  "crowd_level": 45,
  "status": "active"
}
```

## Technical Details

### Marker Display
- All markers now use **BitmapDescriptor.hueRed** (consistent KSRTC red theme)
- InfoWindow shows emoji icons for clarity: 🚌 Bus, 👤 Driver, 👥 Crowd
- Marker anchor set to center (0.5, 0.5) for precise positioning

### Search & Filter
- Searches across: bus_number, number_plate, driver_name, route_name
- **Case-insensitive** matching
- Auto-selects unique match with 300ms delay
- Dropdown sorted by relevance (exact matches first)

### Map Navigation
- Initial zoom: 16 (street level)
- Auto-center animation: 500ms delay after selection
- Supports string or numeric coordinate formats
- Handles edge cases: null coordinates, parse errors

## Files Modified
- `lib/screens/user/track_live_route_screen.dart`
  - `_loadAllActiveBuses()` - Added number_plate fallback
  - `_updateSuggestions()` - Added auto-select for unique match
  - `_updateMapMarker()` - Changed to red marker
  - `_buildSuggestionsDropdown()` - Display format update

## Testing Checklist
- ✅ Search by bus number works
- ✅ Search by number plate (KA-5008) works
- ✅ Search by driver name works
- ✅ Auto-navigation to searched bus works
- ✅ Dropdown shows correct format: BUS_NUMBER (NUMBER_PLATE)
- ✅ No compilation errors
- ⚠️ Verify driver location appears when trip starts

## Known Limitations
1. **Bus Logo**: Uses standard red marker (not custom bus icon)
   - To add custom logo: Would need to generate BitmapDescriptor from asset
   - Recommend: Create SVG with bus icon and number plate overlay

2. **Driver Tracking**: Depends on API providing driver GPS updates
   - Requires confirmation that `/buses/active-with-location` includes active driver trips
   - May need separate endpoint for active drivers if buses and drivers tracked separately

3. **Real-time Updates**: Currently refreshes every 5 seconds when a bus is selected
   - Driver locations would need same refresh interval
   - Consider WebSocket for more frequent updates

## Future Enhancements
1. Add custom bus icon marker with bus number overlay
2. Integrate separate driver tracking if API provides it
3. Add clustering for multiple buses in same area
4. Add route polyline showing bus path
5. Add estimated arrival time (ETA) for selected bus
