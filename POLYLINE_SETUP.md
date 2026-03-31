# Route Polyline Visualization Setup

## Overview
Route polylines display the actual path buses take on the map, connecting stops with smooth lines using Google Directions API or simple straight-line fallback.

## Implementation

### 1. DirectionsService
**File:** `lib/services/directions_service.dart`

**Features:**
- Google Directions API integration for accurate route paths
- Automatic waypoint handling for stops
- Polyline decoding using `flutter_polyline_points`
- Fallback to straight-line connections when API unavailable
- Customizable polyline appearance (color, width, dash patterns)

**Key Methods:**
```dart
// Fetch polyline from Google Directions API
Future<List<LatLng>?> getRoutePolyline({
  required LatLng origin,
  required LatLng destination,
  List<LatLng>? waypoints,
})

// Get polyline from RouteModel stops
Future<List<LatLng>?> getRoutePolylineFromStops(RouteModel route)

// Simple straight-line fallback
List<LatLng> getSimplePolylineFromStops(RouteModel route)

// Create styled Polyline object
Polyline createPolyline({
  required String polylineId,
  required List<LatLng> points,
  required Color color,
  double width = 5.0,
})
```

### 2. BusMapScreen Integration
**File:** `lib/screens/user/bus_map_screen.dart`

**New Features:**
- Automatic route polyline loading when viewing route buses
- Stop markers with orange color for easy identification
- Auto-fit camera to show entire route
- Real-time bus markers overlaid on route

**Visual Elements:**
- 🔵 **Route Polyline** - Dashed blue line showing bus path
- 🟠 **Stop Markers** - Orange markers at each stop
- 🔴/🔵 **Bus Markers** - Red (EXPRESS) or Blue (NORMAL) for active buses

## Google Maps API Key Setup

**Important:** You need a Google Maps API key for full polyline functionality.

### Steps:
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable **Directions API** and **Maps SDK for Android/iOS**
4. Create API credentials (API Key)
5. Update the key in `lib/services/directions_service.dart`:

```dart
static const String _googleApiKey = 'YOUR_ACTUAL_API_KEY_HERE';
```

### Without API Key
The system falls back to simple straight-line connections between stops:
- No API calls made
- Direct lines drawn between consecutive stops
- Still functional for basic route visualization

## How It Works

### Route with Polyline Flow:
1. User views route buses on `BusMapScreen`
2. System fetches route details from API
3. `_loadRoutePolyline()` called automatically
4. Attempts Google Directions API request with all stops
5. If successful: Displays smooth curved route path
6. If fails: Falls back to straight-line connections
7. Stop markers added at each waypoint
8. Camera auto-adjusts to show full route
9. Bus markers update in real-time via WebSocket

### Visual Hierarchy:
- Bottom layer: Route polyline (blue dashed line)
- Middle layer: Stop markers (orange pins)
- Top layer: Active bus markers (red/blue pins)

## Testing

### With API Key:
```dart
// Navigate to route map
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => BusMapScreen(routeId: 'R001'),
  ),
);
```

You should see:
- Smooth curved route following actual roads
- Stop markers at each waypoint
- Route automatically fitted in view
- Buses updating positions in real-time

### Without API Key:
Same navigation, but:
- Straight lines between stops
- Polyline still visible and functional
- All other features work normally

## Customization

### Change Polyline Color:
```dart
// In bus_map_screen.dart, _loadRoutePolyline()
final polyline = _directionsService.createPolyline(
  polylineId: 'route_${widget.routeId}',
  points: polylineCoordinates,
  color: Colors.green, // Change this
  width: 6.0,
);
```

### Change Line Width:
```dart
color: AppColors.primaryColor,
width: 8.0, // Make thicker
```

### Remove Dash Pattern:
In `directions_service.dart`:
```dart
Polyline(
  // ... other properties
  patterns: [], // Remove dashed effect
)
```

### Change Stop Marker Color:
In `bus_map_screen.dart`, `_addStopMarkers()`:
```dart
icon: BitmapDescriptor.defaultMarkerWithHue(
  BitmapDescriptor.hueGreen, // Change from hueOrange
),
```

## Benefits

1. **Better UX** - Users see actual route paths, not just bus dots
2. **Visual Clarity** - Understand which roads buses travel
3. **Stop Awareness** - See all stops along the route
4. **Professional Look** - Polished, production-ready appearance
5. **Graceful Degradation** - Works even without API key

## Next Steps

- Add route selection UI for users to browse available routes
- Show estimated travel time along polyline
- Highlight current segment between stops
- Add traffic layer integration
- Animate bus movement along polyline path
