import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../models/pass_model.dart';
import '../../services/api_service.dart';
import 'pass_purchase_screen.dart';

class PassManagementScreen extends StatefulWidget {
  const PassManagementScreen({super.key});

  @override
  State<PassManagementScreen> createState() => _PassManagementScreenState();
}

class _PassManagementScreenState extends State<PassManagementScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<PassModel> _activePasses = [];
  List<PassModel> _expiredPasses = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadPasses();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPasses() async {
    setState(() => _isLoading = true);

    try {
      final response = await ApiService.getMyPasses();

      if (response['success'] == true) {
        final List<dynamic> passesData = response['data'];
        final passes =
            passesData.map((json) => PassModel.fromJson(json)).toList();

        // Separate active and expired passes
        final now = DateTime.now();
        setState(() {
          _activePasses =
              passes.where((pass) => pass.validUntil.isAfter(now)).toList();
          _expiredPasses =
              passes.where((pass) => pass.validUntil.isBefore(now)).toList();
        });
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Failed to load passes: ${response['error']}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading passes: $e')),
        );
      }
      // Set empty lists on error
      setState(() {
        _activePasses = [];
        _expiredPasses = [];
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('🎫 My Tickets/Pass',
              style:
                  TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          backgroundColor: AppColors.primaryColor,
          elevation: 0,
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primaryColor, AppColors.accentColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('🎫 My Tickets/Pass',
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
              color: AppColors.secondaryColor,
              shape: BoxShape.circle,
            ),
            child: const Text(
              'SOS',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                  color: Colors.white),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'ACTIVE PASSES'),
            Tab(text: 'EXPIRED'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPassList(_activePasses, isActive: true),
          _buildPassList(_expiredPasses, isActive: false),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const PassPurchaseScreen(),
            ),
          );

          // Reload passes if purchase was successful
          if (result == true) {
            _loadPasses();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Buy New Pass'),
        backgroundColor: AppColors.primaryColor,
      ),
    );
  }

  Widget _buildPassList(List<PassModel> passes, {required bool isActive}) {
    if (passes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? Icons.confirmation_number_outlined : Icons.history,
              size: 64,
              color: Colors.grey,
            ),
            const SizedBox(height: 16),
            Text(
              isActive ? 'No active passes' : 'No expired passes',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: passes.length,
      itemBuilder: (context, index) =>
          _buildPassCard(passes[index], isActive: isActive),
    );
  }

  Widget _buildPassCard(PassModel pass, {required bool isActive}) {
    final passTypeColors = {
      'DAILY': AppColors.iconBlue,
      'WEEKLY': AppColors.iconOrange,
      'MONTHLY': AppColors.iconPurple,
    };

    final color = passTypeColors[pass.passType] ?? AppColors.primaryColor;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color.withOpacity(0.1), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${pass.passType} PASS',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${pass.daysRemaining()} days left',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w600,
                          fontSize: 11,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.trip_origin, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pass.origin,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Icon(Icons.arrow_forward, color: color, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pass.destination,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    _buildPassInfo('Pass ID', '#${pass.id}'),
                    _buildPassInfo(
                        'Distance', '${pass.distance.toStringAsFixed(1)} km'),
                    _buildPassInfo(
                        'Fare Paid', '₹${pass.fare.toStringAsFixed(0)}'),
                    _buildPassInfo(
                      'Valid Period',
                      '${_formatDate(pass.validFrom)} - ${_formatDate(pass.validUntil)}',
                    ),
                    _buildPassInfo(
                      'CO₂ Saved',
                      '${pass.co2Saved.toStringAsFixed(2)} kg',
                      valueColor: Colors.green,
                    ),
                  ],
                ),
              ),
              if (isActive) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showQRCode(pass),
                        icon: const Icon(Icons.qr_code),
                        label: const Text('Show QR'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.download),
                        label: const Text('Download'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPassInfo(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(color: AppColors.textLight, fontSize: 13)),
          Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textDark,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  void _showQRCode(PassModel pass) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pass QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 200,
              height: 200,
              color: Colors.grey.shade200,
              child: const Center(
                child: Icon(Icons.qr_code, size: 150, color: Colors.black),
              ),
            ),
            const SizedBox(height: 16),
            Text('Pass ID: #${pass.id}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('${pass.origin} → ${pass.destination}'),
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
}
