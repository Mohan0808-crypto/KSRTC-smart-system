import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class DepotAssignmentManager extends StatefulWidget {
  final int depotId;

  const DepotAssignmentManager({super.key, required this.depotId});

  @override
  State<DepotAssignmentManager> createState() => _DepotAssignmentManagerState();
}

class _DepotAssignmentManagerState extends State<DepotAssignmentManager> {
  bool _isLoading = false;
  List<dynamic> _schedules = [];
  List<dynamic> _drivers = [];
  List<dynamic> _buses = [];
  List<String> _availableLocations = [];
  String _selectedOrigin = '';
  String _selectedDestination = '';
  String _selectedRouteMode = 'ALL';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Load today's schedules
      final schedulesResult = await ApiService.get(
        '/schedules?depotId=${widget.depotId}&date=${DateTime.now().toIso8601String().split('T')[0]}',
        requiresAuth: true,
      );

      // Load available drivers
      final driversResult = await ApiService.get(
        '/depot/drivers',
        requiresAuth: true,
        queryParams: {
          'depot_id': widget.depotId.toString(),
          'assigned_date': DateTime.now().toIso8601String().split('T')[0],
        },
      );

      final locationsResult = await ApiService.get(
        '/schedules/locations/available',
        requiresAuth: true,
      );

      // Load buses
      final busesResult = await ApiService.get(
        '/buses?depotId=${widget.depotId}',
        requiresAuth: true,
      );

      if (mounted) {
        setState(() {
          _schedules = schedulesResult['data'] ?? [];
          _drivers = driversResult['data'] ?? [];
          _buses = busesResult['data'] ?? [];
          final locationData = locationsResult['data'] as List<dynamic>? ?? [];
          _availableLocations = locationData
              .map((item) => (item['location'] ?? '').toString().trim())
              .where((value) => value.isNotEmpty)
              .toSet()
              .toList()
            ..sort();
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading data: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _normalizeBusType(dynamic value) {
    final type = (value ?? '').toString().trim().toUpperCase();
    if (type.contains('EXPRESS')) return 'EXPRESS';
    if (type.isEmpty) return 'NORMAL';
    return 'NORMAL';
  }

  List<dynamic> _getFilteredSchedules() {
    return _schedules.where((schedule) {
      final origin = (schedule['origin'] ?? '').toString().toLowerCase();
      final destination =
          (schedule['destination'] ?? '').toString().toLowerCase();
      final mode = _normalizeBusType(schedule['bus_type']);

      final originMatch = _selectedOrigin.isEmpty ||
          origin.contains(_selectedOrigin.toLowerCase()) ||
          destination.contains(_selectedOrigin.toLowerCase());
      final destinationMatch = _selectedDestination.isEmpty ||
          destination.contains(_selectedDestination.toLowerCase()) ||
          origin.contains(_selectedDestination.toLowerCase());
      final modeMatch =
          _selectedRouteMode == 'ALL' || mode == _selectedRouteMode;

      return originMatch && destinationMatch && modeMatch;
    }).toList();
  }

  Widget _buildLocationAutocomplete({
    required String hint,
    required String initialValue,
    required ValueChanged<String> onChanged,
  }) {
    return Autocomplete<String>(
      initialValue: TextEditingValue(text: initialValue),
      optionsBuilder: (textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) return _availableLocations;
        return _availableLocations
            .where((location) => location.toLowerCase().contains(query));
      },
      onSelected: onChanged,
      fieldViewBuilder: (context, textController, focusNode, onSubmit) {
        return TextField(
          controller: textController,
          focusNode: focusNode,
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onChanged: onChanged,
        );
      },
    );
  }

  Widget _buildScheduleFilters() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Filter by Route',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildLocationAutocomplete(
            hint: 'Origin location',
            initialValue: _selectedOrigin,
            onChanged: (value) =>
                setState(() => _selectedOrigin = value.trim()),
          ),
          const SizedBox(height: 8),
          _buildLocationAutocomplete(
            hint: 'Destination location',
            initialValue: _selectedDestination,
            onChanged: (value) =>
                setState(() => _selectedDestination = value.trim()),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedRouteMode,
            decoration: const InputDecoration(
              isDense: true,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.alt_route, size: 18),
            ),
            items: const [
              DropdownMenuItem(value: 'ALL', child: Text('All')),
              DropdownMenuItem(
                  value: 'EXPRESS', child: Text('Express (Direct)')),
              DropdownMenuItem(
                  value: 'NORMAL', child: Text('Normal (With Stops)')),
            ],
            onChanged: (value) {
              setState(() => _selectedRouteMode = value ?? 'ALL');
            },
          ),
        ],
      ),
    );
  }

  Future<void> _assignDriver(dynamic schedule) async {
    // Show dialog to select driver and bus
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => _AssignmentDialog(
        drivers: _drivers,
        buses: _buses,
        schedule: schedule,
      ),
    );

    if (result != null &&
        result['driverId'] != null &&
        result['busId'] != null) {
      setState(() => _isLoading = true);
      try {
        final apiResult = await ApiService.post(
          '/assignments/assign',
          {
            'schedule_id': schedule['id'],
            'driver_id': result['driverId'],
            'bus_id': result['busId'],
            'assigned_date': DateTime.now().toIso8601String().split('T')[0],
          },
          requiresAuth: true,
        );

        if (apiResult['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Driver assigned successfully'),
              backgroundColor: Colors.green,
            ),
          );
          _loadData(); // Reload data
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error assigning driver: $e')),
        );
      } finally {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSchedules = _getFilteredSchedules();

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_schedules.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            const Text('No schedules for today'),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildScheduleFilters(),
          if (filteredSchedules.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 20),
              child: Center(
                child: Text(
                  'No schedules match selected route filters',
                  style: TextStyle(color: Colors.grey[600]),
                ),
              ),
            )
          else
            ...filteredSchedules.map(_buildScheduleCard),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(dynamic schedule) {
    final route = '${schedule['origin']} → ${schedule['destination']}';
    final departureTime =
        schedule['departure_time']?.toString().substring(0, 5) ?? '--:--';
    final busNumber = schedule['bus_number'] ?? 'Unassigned';
    final driverName = schedule['driver_name'] ?? 'Unassigned';
    final hasAssignment = schedule['driver_name'] != null;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: hasAssignment ? Colors.green : Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    hasAssignment ? 'ASSIGNED' : 'PENDING',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(Icons.schedule, size: 16, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  departureTime,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              route,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.directions_bus,
                              size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(busNumber, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.person,
                              size: 16, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(driverName,
                              style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _assignDriver(schedule),
                  icon: Icon(hasAssignment ? Icons.edit : Icons.add, size: 18),
                  label: Text(hasAssignment ? 'Reassign' : 'Assign'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: hasAssignment ? Colors.blue : Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AssignmentDialog extends StatefulWidget {
  final List<dynamic> drivers;
  final List<dynamic> buses;
  final dynamic schedule;

  const _AssignmentDialog({
    required this.drivers,
    required this.buses,
    required this.schedule,
  });

  @override
  State<_AssignmentDialog> createState() => _AssignmentDialogState();
}

class _AssignmentDialogState extends State<_AssignmentDialog> {
  int? _selectedDriverId;
  int? _selectedBusId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Assign Driver & Bus'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.schedule['origin']} → ${widget.schedule['destination']}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              'Departure: ${widget.schedule['departure_time']?.toString().substring(0, 5)}',
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            const Text('Select Driver:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...widget.drivers.map((driver) {
              return RadioListTile<int>(
                title: Text(driver['full_name'] ?? driver['username']),
                subtitle: Text(driver['phone'] ?? ''),
                value: driver['id'],
                groupValue: _selectedDriverId,
                onChanged: (value) => setState(() => _selectedDriverId = value),
              );
            }),
            const SizedBox(height: 16),
            const Text('Select Bus:',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            ...widget.buses.map((bus) {
              return RadioListTile<int>(
                title: Text(bus['bus_number'] ?? 'Bus ${bus['id']}'),
                subtitle:
                    Text('${bus['bus_type']} - Capacity: ${bus['capacity']}'),
                value: bus['id'],
                groupValue: _selectedBusId,
                onChanged: (value) => setState(() => _selectedBusId = value),
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedDriverId != null && _selectedBusId != null
              ? () => Navigator.pop(context, {
                    'driverId': _selectedDriverId,
                    'busId': _selectedBusId,
                  })
              : null,
          child: const Text('Assign'),
        ),
      ],
    );
  }
}
