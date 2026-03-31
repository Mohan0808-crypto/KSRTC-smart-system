import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';

class ManageSchedulesScreen extends StatelessWidget {
  const ManageSchedulesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Schedules')),
      body: const Center(
        child: Text('Manage Schedules - Coming Soon'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Create schedule feature coming soon!'),
              backgroundColor: AppColors.infoColor,
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Create Schedule'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }
}
