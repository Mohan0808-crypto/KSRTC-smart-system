import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:provider/provider.dart';
import '../providers/location_provider.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

class LocationSuggestion {
  final String label;
  final double lat;
  final double lng;
  final String? type; // stop, depot, place
  LocationSuggestion({required this.label, required this.lat, required this.lng, this.type});
}

class LocationSearchField extends StatefulWidget {
  final TextEditingController controller;
  final String labelText;
  final void Function(LocationSuggestion)? onSelected;
  final EdgeInsetsGeometry? margin;
  final Future<List<LocationSuggestion>> Function(String query)? fetchSuggestions;
  final bool enableGeocoding;
  final bool enableNearbyStops;
  final int maxResults;
  final bool showDefaultsOnFocus;

  const LocationSearchField({
    super.key,
    required this.controller,
    required this.labelText,
    this.onSelected,
    this.margin,
    this.fetchSuggestions,
    this.enableGeocoding = true,
    this.enableNearbyStops = true,
    this.maxResults = 8,
    this.showDefaultsOnFocus = true,
  });

  @override
  State<LocationSearchField> createState() => _LocationSearchFieldState();
}

class _LocationSearchFieldState extends State<LocationSearchField> {
  final _focusNode = FocusNode();
  final List<LocationSuggestion> _suggestions = [];
  bool _loading = false;
  Timer? _debounce;
  late final List<LocationSuggestion> _defaultPlaces;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focusNode.addListener(_onFocusChange);

    // Popular/default places for fallback suggestions
    _defaultPlaces = [
      LocationSuggestion(label: 'Bangalore Central', lat: 12.9716, lng: 77.5946, type: 'place'),
      LocationSuggestion(label: 'Electronic City', lat: 12.8456, lng: 77.6603, type: 'place'),
      LocationSuggestion(label: 'Mysore', lat: 12.2958, lng: 76.6394, type: 'place'),
      LocationSuggestion(label: 'Hosur', lat: 12.7409, lng: 77.8253, type: 'place'),
      LocationSuggestion(label: 'Kolar', lat: 13.1360, lng: 78.1293, type: 'place'),
      LocationSuggestion(label: 'Belgaum', lat: 15.8497, lng: 74.4977, type: 'place'),
      LocationSuggestion(label: 'Tirupati', lat: 13.6288, lng: 79.4192, type: 'place'),
      LocationSuggestion(label: 'HSR Layout', lat: 12.9103, lng: 77.6412, type: 'place'),
      LocationSuggestion(label: 'Silk Board', lat: 12.9165, lng: 77.6209, type: 'place'),
      LocationSuggestion(label: 'Kengeri', lat: 12.9141, lng: 77.4904, type: 'place'),
    ];
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.controller.removeListener(_onChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    if (widget.showDefaultsOnFocus && _focusNode.hasFocus && widget.controller.text.trim().isEmpty) {
      debugPrint('🟢 Focus gained on ${widget.labelText}, showing default suggestions');
      setState(() {
        _suggestions
          ..clear()
          ..addAll(_defaultPlaces.take(widget.maxResults));
      });
    }
  }

  void _onChanged() {
    _debounce?.cancel();
    debugPrint('⌨️ Input changed for ${widget.labelText}: "${widget.controller.text}"');
    _debounce = Timer(const Duration(milliseconds: 300), _loadSuggestions);
  }

  Future<void> _loadSuggestions() async {
    final query = widget.controller.text.trim();
    if (query.isEmpty) {
      if (widget.showDefaultsOnFocus && _focusNode.hasFocus) {
        debugPrint('ℹ️ Empty query with focus for ${widget.labelText}, showing defaults');
        setState(() {
          _suggestions
            ..clear()
            ..addAll(_defaultPlaces.take(widget.maxResults));
        });
      } else {
        debugPrint('ℹ️ Empty query without focus for ${widget.labelText}, clearing suggestions');
        setState(() => _suggestions.clear());
      }
      return;
    }
    setState(() => _loading = true);

    try {
      final List<LocationSuggestion> results = [];
      // Custom fetcher if provided (e.g., route/stop cache from providers)
      if (widget.fetchSuggestions != null) {
        debugPrint('🔎 Using custom suggestion fetcher for ${widget.labelText}');
        final custom = await widget.fetchSuggestions!(query);
        results.addAll(custom);
      } else {
        final locationProvider = Provider.of<LocationProvider>(context, listen: false);
        await locationProvider.getCurrentLocation();

        // Nearby stops from API (if we have location and allowed)
        if (widget.enableNearbyStops &&
            locationProvider.currentLatitude != null &&
            locationProvider.currentLongitude != null) {
          debugPrint('📡 Fetching nearby stops for suggestions');
          final resp = await ApiService.getNearbyStops(
            locationProvider.currentLatitude!,
            locationProvider.currentLongitude!,
            radius: 10,
          );
          if (resp['success'] == true) {
            final List data = resp['data'];
            for (final item in data) {
              final name = item['stop_name'] ?? item['name'] ?? 'Stop';
              results.add(LocationSuggestion(
                label: name,
                lat: (item['latitude'] ?? item['lat'])?.toDouble() ?? 0.0,
                lng: (item['longitude'] ?? item['lng'])?.toDouble() ?? 0.0,
                type: 'stop',
              ));
            }
          }
        }

        // Geocoding for free-form place names
        if (widget.enableGeocoding) {
          debugPrint('🌐 Geocoding "$query" for suggestions');
          final geo = await geocoding.locationFromAddress(query).catchError((_) => <geocoding.Location>[]);
          for (final loc in geo) {
            results.add(LocationSuggestion(
              label: query,
              lat: loc.latitude,
              lng: loc.longitude,
              type: 'place',
            ));
          }
        }
      }

      // 3) Fallback: default places filtered by query
      if (results.isEmpty) {
        debugPrint('🧰 Fallback to default places for "$query"');
        final q = query.toLowerCase();
        results.addAll(
          _defaultPlaces.where((p) => p.label.toLowerCase().contains(q)),
        );
      }

      // De-duplicate by label
      final seen = <String>{};
      final unique = <LocationSuggestion>[];
      for (final r in results) {
        if (seen.add(r.label.toLowerCase())) unique.add(r);
      }

      setState(() {
        _suggestions
          ..clear()
          ..addAll(unique.take(widget.maxResults));
      });
      debugPrint('✅ Suggestions ready (${_suggestions.length}) for ${widget.labelText}');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      decoration: InputDecoration(
        labelText: widget.labelText,
        prefixIcon: const Icon(Icons.location_on_outlined),
        suffixIcon: _loading
            ? const Padding(
                padding: EdgeInsets.all(8.0),
                child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
      ),
      textCapitalization: TextCapitalization.words,
    );

    return Container(
      margin: widget.margin,
      child: Column(
        children: [
          field,
          if (_suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8)],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) {
                  final s = _suggestions[i];
                  final icon = s.type == 'stop' ? Icons.bus_alert : Icons.place;
                  return ListTile(
                    leading: Icon(icon, color: AppColors.primaryColor),
                    title: Text(s.label),
                    subtitle: Text('${s.lat.toStringAsFixed(5)}, ${s.lng.toStringAsFixed(5)}'),
                    onTap: () {
                      widget.controller.text = s.label;
                      _suggestions.clear();
                      setState(() {});
                      widget.onSelected?.call(s);
                      FocusScope.of(context).unfocus();
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
