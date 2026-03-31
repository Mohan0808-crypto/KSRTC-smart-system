import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../models/bus_model.dart';

class ManageBusesScreen extends StatefulWidget {
  const ManageBusesScreen({super.key});

  @override
  State<ManageBusesScreen> createState() => _ManageBusesScreenState();
}

class _ManageBusesScreenState extends State<ManageBusesScreen> {
  String _selectedStatus = 'All';
  List<BusModel> _buses = [];
  List<BusModel> _filteredBuses = [];

  @override
  void initState() {
    super.initState();
    _loadBuses();
  }

  void _loadBuses() {
    // TODO: Load from API
    _buses = [
      BusModel(
        id: 1,
        depotId: 1,
        busNumber: 'KA-01-AB-1234',
        numberPlate: 'KA-01-AB-1234',
        busType: 'EXPRESS',
        routeId: 'BLR-HSR-001',
        driverId: 1,
        driverName: 'Ravi K',
        status: 'ON_TIME',
        crowdLevel: 42,
        nextStop: 'HSR Layout',
        estimatedArrival: DateTime.now().add(const Duration(minutes: 8)),
        lastUpdated: DateTime.now(),
        isActive: true,
      ),
      BusModel(
        id: 2,
        depotId: 1,
        busNumber: 'KA-01-AB-5678',
        numberPlate: 'KA-01-AB-5678',
        busType: 'NON_EXPRESS',
        routeId: 'BLR-KLG-001',
        driverId: 2,
        driverName: 'Suresh M',
        status: 'DELAYED',
        crowdLevel: 65,
        nextStop: 'Kengeri',
        estimatedArrival: DateTime.now().add(const Duration(minutes: 18)),
        lastUpdated: DateTime.now(),
        isActive: true,
      ),
      BusModel(
        id: 3,
        depotId: 1,
        busNumber: 'KA-01-AB-9012',
        numberPlate: 'KA-01-AB-9012',
        busType: 'EXPRESS',
        routeId: 'BLR-HSR-002',
        driverId: 3,
        driverName: 'Priya S',
        status: 'FAST',
        crowdLevel: 25,
        nextStop: 'Silk Board',
        estimatedArrival: DateTime.now().add(const Duration(minutes: 5)),
        lastUpdated: DateTime.now(),
        isActive: true,
      ),
      BusModel(
        id: 4,
        depotId: 1,
        busNumber: 'KA-01-AB-3456',
        numberPlate: 'KA-01-AB-3456',
        busType: 'NON_EXPRESS',
        routeId: 'BLR-HSR-003',
        driverId: 4,
        driverName: 'Anil P',
        status: 'TRAFFIC',
        crowdLevel: 78,
        nextStop: 'BTM',
        estimatedArrival: DateTime.now().add(const Duration(minutes: 25)),
        lastUpdated: DateTime.now(),
        isActive: false,
      ),
    ];
    _filteredBuses = _buses;
  }

  void _filterBuses(String status) {
    setState(() {
      _selectedStatus = status;
      if (status == 'All') {
        _filteredBuses = _buses;
      } else {
        _filteredBuses = _buses.where((bus) => bus.status == status).toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Buses'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () {
              _showFilterDialog();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildStatusFilter(),
          Expanded(
            child: _filteredBuses.isEmpty
                ? const Center(child: Text('No buses found'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredBuses.length,
                    itemBuilder: (context, index) {
                      return _buildBusCard(_filteredBuses[index]);
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          _showAddBusDialog();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Bus'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }

  Widget _buildStatusFilter() {
    final statuses = ['All', 'ON_TIME', 'DELAYED', 'FAST', 'TRAFFIC'];

    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: statuses.length,
        itemBuilder: (context, index) {
          final status = statuses[index];
          final isSelected = _selectedStatus == status;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(status),
              selected: isSelected,
              onSelected: (selected) {
                if (selected) _filterBuses(status);
              },
              selectedColor: AppColors.primaryColor,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBusCard(BusModel bus) {
    final statusColors = {
      'ON_TIME': Colors.green,
      'DELAYED': Colors.orange,
      'FAST': Colors.blue,
      'TRAFFIC': Colors.red,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _showBusDetails(bus),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    bus.busNumber,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColors[bus.status]?.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      bus.status,
                      style: TextStyle(
                        color: statusColors[bus.status],
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(Icons.category, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text('Type: ${bus.busType}'),
                  const SizedBox(width: 16),
                  Icon(Icons.confirmation_number,
                      size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text('Plate: ${bus.numberPlate}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.route, size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text('Route: ${bus.routeId}'),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.access_time,
                      size: 16, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text('ETA: ${_formatDateTime(bus.estimatedArrival)}'),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime? date) {
    if (date == null) return 'Unknown';
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} $h:$m';
  }

  void _showBusDetails(BusModel bus) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            padding: const EdgeInsets.all(24),
            child: ListView(
              controller: scrollController,
              children: [
                Text(
                  bus.busNumber,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                _buildDetailRow('Type', bus.busType),
                _buildDetailRow('Status', bus.status),
                _buildDetailRow('Number Plate', bus.numberPlate),
                _buildDetailRow('Route ID', bus.routeId),
                if (bus.driverName != null)
                  _buildDetailRow('Driver', bus.driverName!),
                _buildDetailRow('Crowd',
                    '${bus.getCrowdStatus()} (${bus.crowdLevel ?? '-'}%)'),
                if (bus.nextStop != null)
                  _buildDetailRow('Next Stop', bus.nextStop!),
                _buildDetailRow('ETA', _formatDateTime(bus.estimatedArrival)),
                _buildDetailRow(
                    'Last Updated', _formatDateTime(bus.lastUpdated)),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _editBus(bus);
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _updateBusStatus(bus);
                        },
                        icon: const Icon(Icons.update),
                        label: const Text('Update Status'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey.shade600),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Buses'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Filter options coming soon...'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAddBusDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Add bus feature coming soon!'),
        backgroundColor: AppColors.infoColor,
      ),
    );
  }

  void _editBus(BusModel bus) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Edit bus ${bus.busNumber}'),
        backgroundColor: AppColors.infoColor,
      ),
    );
  }

  void _updateBusStatus(BusModel bus) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update ${bus.busNumber} Status'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('ON_TIME'),
              leading: Radio(
                value: 'ON_TIME',
                groupValue: bus.status,
                onChanged: (value) {},
              ),
            ),
            ListTile(
              title: const Text('DELAYED'),
              leading: Radio(
                value: 'DELAYED',
                groupValue: bus.status,
                onChanged: (value) {},
              ),
            ),
            ListTile(
              title: const Text('FAST'),
              leading: Radio(
                value: 'FAST',
                groupValue: bus.status,
                onChanged: (value) {},
              ),
            ),
            ListTile(
              title: const Text('TRAFFIC'),
              leading: Radio(
                value: 'TRAFFIC',
                groupValue: bus.status,
                onChanged: (value) {},
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Status updated successfully!'),
                  backgroundColor: Colors.green,
                ),
              );
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );
  }
}
