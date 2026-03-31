import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TestCredentialsDialog extends StatelessWidget {
  const TestCredentialsDialog({super.key});

  static void show(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const TestCredentialsDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.info_outline, color: Colors.blue),
          SizedBox(width: 8),
          Text('Test Credentials'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSection(
              '👑 Super Admin',
              [
                'Username: superadmin',
                'Password: admin123',
              ],
            ),
            const Divider(),
            _buildSection(
              '🏢 Depot Admins (Password: depot123)',
              [
                'admin_bangalore',
                'admin_mysore',
                'admin_hosur',
                'admin_kolar',
                '... etc (see all 15 locations)',
              ],
            ),
            const Divider(),
            _buildSection(
              '🚗 Drivers (Password: driver123)',
              [
                'driver1',
                'driver2',
                'driver3',
                '... up to driver15',
              ],
            ),
            const Divider(),
            _buildSection(
              '👤 Regular User',
              [
                'Username: testuser',
                'Password: user123',
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          onPressed: () {
            Clipboard.setData(const ClipboardData(text: 'superadmin'));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Copied "superadmin" to clipboard')),
            );
          },
          icon: const Icon(Icons.copy, size: 18),
          label: const Text('Copy Admin'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(left: 8, bottom: 4),
              child: Text(
                item,
                style: const TextStyle(
                  fontSize: 13,
                  fontFamily: 'monospace',
                ),
              ),
            )),
        const SizedBox(height: 8),
      ],
    );
  }
}
