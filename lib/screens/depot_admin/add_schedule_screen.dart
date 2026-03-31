import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class AddScheduleScreen extends StatefulWidget {
  final int depotId;

  const AddScheduleScreen({
    super.key,
    required this.depotId,
  });

  @override
  State<AddScheduleScreen> createState() => _AddScheduleScreenState();
}

class _AddScheduleScreenState extends State<AddScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  List<dynamic> _routes = [];
  List<dynamic> _buses = [];
  List<dynamic> _drivers = [];

  int? _selectedRouteId;
  int? _selectedBusId;
  int? _selectedDriverId;
  TimeOfDay? _departureTime;
  DateTime? _assignedDate;

  @override
  void initState() {
    super.initState();
    _assignedDate = DateTime.now();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      // Load routes
      final routeResult =
          await ApiService.get('/depot/available-routes', requiresAuth: true);
      if (routeResult['success'] == true) {
        setState(() {
          _routes = routeResult['data'] ?? [];
        });
      } else {
        final fallbackRouteResult =
            await ApiService.get('/routes', requiresAuth: true);
        if (fallbackRouteResult['success'] == true) {
          setState(() {
            _routes = fallbackRouteResult['data'] ?? [];
          });
        }
      }

      // Load buses for this depot
      final busResult = await ApiService.get(
        '/depot/buses',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );
      if (busResult['success'] == true) {
        setState(() {
          _buses = busResult['data'] ?? [];
        });
      }

      // Load drivers for this depot
      final driverResult = await ApiService.get(
        '/depot/drivers',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );
      if (driverResult['success'] == true) {
        setState(() {
          _drivers = driverResult['data'] ?? [];
        });
      }
    } catch (e) {
      try {
        final fallbackRouteResult =
            await ApiService.get('/routes', requiresAuth: true);
        if (fallbackRouteResult['success'] == true) {
          setState(() {
            _routes = fallbackRouteResult['data'] ?? [];
          });
        }
      } catch (_) {}

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading data: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _selectDepartureTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _departureTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _departureTime = picked;
      });
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _assignedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() {
        _assignedDate = picked;
      });
    }
  }

  Future<void> _createSchedule() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRouteId == null ||
        _selectedBusId == null ||
        _selectedDriverId == null ||
        _departureTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.post(
        '/depot/schedules',
        {
          'route_id': _selectedRouteId,
          'bus_id': _selectedBusId,
          'driver_id': _selectedDriverId,
          'departure_time':
              '${_departureTime!.hour.toString().padLeft(2, '0')}:${_departureTime!.minute.toString().padLeft(2, '0')}:00',
          'assigned_date': _assignedDate!.toIso8601String().split('T')[0],
          'depot_id': widget.depotId,
        },
        requiresAuth: true,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Schedule created successfully')),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(result['message'] ?? 'Failed to create schedule')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Schedule'),
        backgroundColor: const Color(0xFF6C3483),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Route Selection
                    const Text(
                      'Select Route',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: _selectedRouteId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Choose a route',
                      ),
                      hint: Text(_routes.isEmpty
                          ? 'No routes available'
                          : 'Choose a route'),
                      items: _routes.map((route) {
                        return DropdownMenuItem<int>(
                          value: route['id'],
                          child: Text(
                            route['route_name'] != null
                                ? '${route['route_name']} (${route['origin'] ?? 'Unknown'} → ${route['destination'] ?? 'Unknown'})'
                                : '${route['origin'] ?? 'Unknown'} → ${route['destination'] ?? 'Unknown'}',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedRouteId = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Please select a route' : null,
                    ),
                    const SizedBox(height: 16),

                    // Bus Selection
                    const Text(
                      'Select Bus',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: _selectedBusId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Choose a bus',
                      ),
                      hint: Text(_buses.isEmpty
                          ? 'No buses available'
                          : 'Choose a bus'),
                      items: _buses.map((bus) {
                        return DropdownMenuItem<int>(
                          value: bus['id'],
                          child:
                              Text('${bus['bus_number']} (${bus['bus_type']})'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedBusId = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Please select a bus' : null,
                    ),
                    const SizedBox(height: 16),

                    // Driver Selection
                    const Text(
                      'Select Driver',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<int>(
                      value: _selectedDriverId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        hintText: 'Choose a driver',
                      ),
                      hint: Text(_drivers.isEmpty
                          ? 'No drivers available'
                          : 'Choose a driver'),
                      items: _drivers.map((driver) {
                        return DropdownMenuItem<int>(
                          value: driver['id'],
                          child: Text(
                              '${driver['full_name']} (${driver['phone']})'),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDriverId = value;
                        });
                      },
                      validator: (value) =>
                          value == null ? 'Please select a driver' : null,
                    ),
                    const SizedBox(height: 16),
                    if (_drivers.isEmpty || _buses.isEmpty || _routes.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.orange.shade200),
                        ),
                        child: Text(
                          'Suggestions: ${_routes.isEmpty ? 'Add routes. ' : ''}${_buses.isEmpty ? 'Add buses. ' : ''}${_drivers.isEmpty ? 'Add drivers.' : ''}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade800,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    if (_drivers.isEmpty || _buses.isEmpty || _routes.isEmpty)
                      const SizedBox(height: 16),

                    // Date Selection
                    const Text(
                      'Assigned Date',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _selectDate,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        child: Text(
                          _assignedDate != null
                              ? '${_assignedDate!.day}/${_assignedDate!.month}/${_assignedDate!.year}'
                              : 'Select date',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Departure Time Selection
                    const Text(
                      'Departure Time',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _selectDepartureTime,
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          suffixIcon: Icon(Icons.access_time),
                        ),
                        child: Text(
                          _departureTime != null
                              ? _departureTime!.format(context)
                              : 'Select time',
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Create Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _createSchedule,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6C3483),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text(
                                'Create Schedule',
                                style: TextStyle(fontSize: 16),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
