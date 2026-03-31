import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class AssignBusScreen extends StatefulWidget {
  final int depotId;

  const AssignBusScreen({super.key, required this.depotId});

  @override
  State<AssignBusScreen> createState() => _AssignBusScreenState();
}

class _AssignBusScreenState extends State<AssignBusScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingBuses = true;
  bool _isLoadingDrivers = true;

  List<dynamic> _buses = [];
  List<dynamic> _drivers = [];
  int? _selectedBusId;
  int? _selectedDriverId;

  @override
  void initState() {
    super.initState();
    _loadBuses();
    _loadDrivers();
  }

  Future<void> _loadBuses() async {
    try {
      final result = await ApiService.get(
        '/depot/buses',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );
      
      setState(() {
        _buses = result['data'] ?? [];
        _isLoadingBuses = false;
      });
    } catch (e) {
      print('Error loading buses: $e');
      setState(() => _isLoadingBuses = false);
    }
  }

  Future<void> _loadDrivers() async {
    try {
      final result = await ApiService.get(
        '/depot/drivers',
        requiresAuth: true,
        queryParams: {'depot_id': widget.depotId.toString()},
      );

      setState(() {
        _drivers = result['data'] ?? [];
        _isLoadingDrivers = false;
      });
    } catch (e) {
      print('Error loading drivers: $e');
      setState(() => _isLoadingDrivers = false);
    }
  }

  Future<void> _assignBus() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBusId == null || _selectedDriverId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select both bus and driver'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.put(
        '/buses/$_selectedBusId/driver',
        {
          'driverId': _selectedDriverId,
        },
        requiresAuth: true,
      );

      if (result['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Bus assigned successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to trigger refresh
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to assign bus');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Assign Bus to Driver 🚌👨‍💼'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: _isLoadingBuses || _isLoadingDrivers
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Bus Selection
                    Text(
                      'Select Bus',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buses.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('No available buses'),
                          )
                        : DropdownButtonFormField<int>(
                            value: _selectedBusId,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: const Icon(Icons.directions_bus),
                              hintText: 'Choose a bus',
                            ),
                            items: _buses.map<DropdownMenuItem<int>>((bus) {
                              return DropdownMenuItem<int>(
                                value: bus['id'],
                                child: Text(
                                  '${bus['bus_number']} (${bus['number_plate']})',
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() => _selectedBusId = value);
                            },
                            validator: (value) {
                              if (value == null) return 'Please select a bus';
                              return null;
                            },
                          ),
                    const SizedBox(height: 24),

                    // Driver Selection
                    Text(
                      'Select Driver',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _drivers.isEmpty
                        ? Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('No available drivers'),
                          )
                        : DropdownButtonFormField<int>(
                            value: _selectedDriverId,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              prefixIcon: const Icon(Icons.person),
                              hintText: 'Choose a driver',
                            ),
                            items: _drivers.map<DropdownMenuItem<int>>((driver) {
                              return DropdownMenuItem<int>(
                                value: driver['id'],
                                child: Text(driver['full_name'] ?? 'Unknown Driver'),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() => _selectedDriverId = value);
                            },
                            validator: (value) {
                              if (value == null) return 'Please select a driver';
                              return null;
                            },
                          ),
                    const SizedBox(height: 32),

                    // Confirmation Card
                    if (_selectedBusId != null && _selectedDriverId != null)
                      Card(
                        color: Colors.blue.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Assignment Summary',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  const Icon(Icons.directions_bus, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Bus: ${_buses.firstWhere((b) => b['id'] == _selectedBusId)['bus_number']}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.person, color: Colors.blue),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Driver: ${_drivers.firstWhere((d) => d['id'] == _selectedDriverId)['full_name']}',
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 32),

                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _assignBus,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                                'Assign Bus',
                                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
