import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class AddBusScreen extends StatefulWidget {
  final int depotId;
  
  const AddBusScreen({super.key, required this.depotId});

  @override
  State<AddBusScreen> createState() => _AddBusScreenState();
}

class _AddBusScreenState extends State<AddBusScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Form fields
  final _busNumberController = TextEditingController();
  final _numberPlateController = TextEditingController();
  final _capacityController = TextEditingController();
  String _busType = 'NORMAL'; // NORMAL, EXPRESS, AC, etc.

  @override
  void dispose() {
    _busNumberController.dispose();
    _numberPlateController.dispose();
    _capacityController.dispose();
    super.dispose();
  }

  Future<void> _addBus() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final result = await ApiService.post(
        '/depot/buses',
        {
          'bus_number': _busNumberController.text,
          'number_plate': _numberPlateController.text,
          'bus_type': _busType,
          'capacity': int.parse(_capacityController.text),
          'depot_id': widget.depotId,
        },
        requiresAuth: true,
      );

      if (result['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Bus added successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true); // Return true to trigger refresh
        }
      } else {
        throw Exception(result['message'] ?? 'Failed to add bus');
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
        title: const Text('Add New Bus 🚌'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bus Number
              Text(
                'Bus Number',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _busNumberController,
                decoration: InputDecoration(
                  hintText: 'e.g., BLR-101',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.directions_bus),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Bus number is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Number Plate
              Text(
                'Number Plate',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _numberPlateController,
                decoration: InputDecoration(
                  hintText: 'e.g., KA-01-AB-1234',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.confirmation_number),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Number plate is required';
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Bus Type
              Text(
                'Bus Type',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _busType,
                items: const [
                  DropdownMenuItem(value: 'NORMAL', child: Text('Normal')),
                  DropdownMenuItem(value: 'EXPRESS', child: Text('Express')),
                  DropdownMenuItem(value: 'AC', child: Text('Air Conditioned')),
                  DropdownMenuItem(value: 'DELUXE', child: Text('Deluxe')),
                ]
                .map((item) => item)
                .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _busType = value);
                  }
                },
                decoration: InputDecoration(
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
              const SizedBox(height: 16),

              // Capacity
              Text(
                'Capacity (Seats)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _capacityController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'e.g., 50',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  prefixIcon: const Icon(Icons.people),
                ),
                validator: (value) {
                  if (value?.isEmpty ?? true) return 'Capacity is required';
                  if (int.tryParse(value!) == null) return 'Enter a valid number';
                  return null;
                },
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _addBus,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          'Add Bus',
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
