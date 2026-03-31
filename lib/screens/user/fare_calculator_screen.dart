import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../widgets/location_search_field.dart'
    show LocationSearchField, LocationSuggestion;
import 'package:provider/provider.dart';
import '../../providers/bus_provider.dart';
import '../../models/route_model.dart';

class FareCalculatorScreen extends StatefulWidget {
  const FareCalculatorScreen({super.key});

  @override
  State<FareCalculatorScreen> createState() => _FareCalculatorScreenState();
}

class _FareCalculatorScreenState extends State<FareCalculatorScreen> {
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  double? _distance;
  Map<String, double>? _fares;
  double? _co2Saved;
  List<LocationSuggestion> _locationCache = [];

  final Map<String, Map<String, double>> _routeDistances = {
    'Bangalore-Kollegal': {'distance': 95.0, 'baseFare': 80.0},
    'Bangalore-Hosur': {'distance': 45.0, 'baseFare': 40.0},
    'Bangalore-Mysore': {'distance': 145.0, 'baseFare': 120.0},
    'Bangalore-Kolar': {'distance': 68.0, 'baseFare': 60.0},
    'Bangalore-Belgaum': {'distance': 502.0, 'baseFare': 450.0},
    'Bangalore-Tirupati': {'distance': 250.0, 'baseFare': 220.0},
  };

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmupRoutes());
  }

  Future<void> _warmupRoutes() async {
    final busProvider = Provider.of<BusProvider>(context, listen: false);
    if (busProvider.routes.isEmpty) {
      await busProvider.fetchRoutes();
    }
    _locationCache = _buildLocationCache(busProvider.routes);
  }

  List<LocationSuggestion> _buildLocationCache(List<RouteModel> routes) {
    final seen = <String>{};
    final cache = <LocationSuggestion>[];

    for (final route in routes) {
      final startLat =
          route.stops.isNotEmpty ? route.stops.first.latitude : 0.0;
      final startLng =
          route.stops.isNotEmpty ? route.stops.first.longitude : 0.0;
      final endLat = route.stops.isNotEmpty ? route.stops.last.latitude : 0.0;
      final endLng = route.stops.isNotEmpty ? route.stops.last.longitude : 0.0;

      if (seen.add(route.origin.toLowerCase())) {
        cache.add(LocationSuggestion(
          label: route.origin,
          lat: startLat,
          lng: startLng,
          type: 'origin',
        ));
      }
      if (seen.add(route.destination.toLowerCase())) {
        cache.add(LocationSuggestion(
          label: route.destination,
          lat: endLat,
          lng: endLng,
          type: 'destination',
        ));
      }

      for (final stop in route.stops) {
        final key = stop.stopName.toLowerCase();
        if (seen.add(key)) {
          cache.add(LocationSuggestion(
            label: stop.stopName,
            lat: stop.latitude,
            lng: stop.longitude,
            type: 'stop',
          ));
        }
      }
    }

    return cache;
  }

  Future<List<LocationSuggestion>> _routeSuggestions(String query) async {
    if (_locationCache.isEmpty) {
      await _warmupRoutes();
    }
    final q = query.toLowerCase();
    return _locationCache
        .where((s) => s.label.toLowerCase().contains(q))
        .take(10)
        .toList();
  }

  void _calculateFare() {
    final origin = _originController.text.trim();
    final destination = _destinationController.text.trim();

    if (origin.isEmpty || destination.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter both origin and destination'),
          backgroundColor: AppColors.warningColor,
        ),
      );
      return;
    }

    // Try to find matching route
    final routeKey = '$origin-$destination';
    final reverseKey = '$destination-$origin';

    Map<String, double>? routeData =
        _routeDistances[routeKey] ?? _routeDistances[reverseKey];

    routeData ??= {'distance': 50.0, 'baseFare': 45.0};

    setState(() {
      _distance = routeData!['distance'];
      final baseFare = routeData['baseFare']!;

      _fares = {
        'single': baseFare,
        'daily': baseFare * 2 * 0.9, // 10% discount for daily pass
        'weekly': baseFare * 2 * 7 * 0.8, // 20% discount for weekly pass
        'monthly': baseFare * 2 * 30 * 0.7, // 30% discount for monthly pass
      };

      // Calculate CO2 saved (0.15 kg per km)
      _co2Saved = _distance! * 0.15;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💵 Fare Calculator',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: AppColors.primaryColor,
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryColor, AppColors.accentColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.all(10),
            decoration: const BoxDecoration(
              color: Colors.amber,
              shape: BoxShape.circle,
            ),
            child: const Text(
              'SOS',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Origin with suggestions
            LocationSearchField(
              controller: _originController,
              labelText: 'Origin',
              fetchSuggestions: _routeSuggestions,
              enableGeocoding: false,
              enableNearbyStops: false,
              showDefaultsOnFocus: true,
              maxResults: 10,
              margin: const EdgeInsets.only(bottom: 16),
            ),
            // Destination with suggestions
            LocationSearchField(
              controller: _destinationController,
              labelText: 'Destination',
              fetchSuggestions: _routeSuggestions,
              enableGeocoding: false,
              enableNearbyStops: false,
              showDefaultsOnFocus: true,
              maxResults: 10,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _calculateFare,
              icon: const Icon(Icons.calculate),
              label: const Text('Calculate Fare'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
            if (_fares != null) ...[
              const SizedBox(height: 30),
              _buildResultCard(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Column(
      children: [
        // Distance and CO2 Info
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildInfoColumn(
                    Icons.straighten,
                    'Distance',
                    '${_distance!.toStringAsFixed(1)} km',
                    Colors.blue,
                  ),
                  Container(width: 1, height: 40, color: Colors.blue.shade200),
                  _buildInfoColumn(
                    Icons.eco,
                    'CO₂ Saved',
                    '${_co2Saved!.toStringAsFixed(2)} kg',
                    Colors.green,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Fare Cards
        _buildFareCard(
          'Single Journey',
          _fares!['single']!,
          Icons.confirmation_number,
          AppColors.iconBlue,
          'One-way trip',
        ),
        const SizedBox(height: 12),
        _buildFareCard(
          'Daily Pass',
          _fares!['daily']!,
          Icons.today,
          AppColors.iconGreen,
          'Unlimited trips for 1 day',
          discount: '10% OFF',
        ),
        const SizedBox(height: 12),
        _buildFareCard(
          'Weekly Pass',
          _fares!['weekly']!,
          Icons.date_range,
          AppColors.iconOrange,
          'Unlimited trips for 7 days',
          discount: '20% OFF',
        ),
        const SizedBox(height: 12),
        _buildFareCard(
          'Monthly Pass',
          _fares!['monthly']!,
          Icons.calendar_month,
          AppColors.iconPurple,
          'Unlimited trips for 30 days',
          discount: '30% OFF',
          isRecommended: true,
        ),
      ],
    );
  }

  Widget _buildInfoColumn(
      IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildFareCard(
    String title,
    double fare,
    IconData icon,
    Color color,
    String description, {
    String? discount,
    bool isRecommended = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isRecommended ? AppColors.primaryColor : Colors.grey.shade300,
          width: isRecommended ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${fare.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    if (discount != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          discount,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (isRecommended)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: const BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(10),
                    bottomLeft: Radius.circular(10),
                  ),
                ),
                child: const Text(
                  'RECOMMENDED',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
