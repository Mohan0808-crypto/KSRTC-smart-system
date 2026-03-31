import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';

class ManageDriversScreen extends StatelessWidget {
  const ManageDriversScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Drivers')),
      body: const Center(
        child: Text('Manage Drivers - Coming Soon'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Add driver feature coming soon!'),
              backgroundColor: AppColors.infoColor,
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Driver'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }
}
