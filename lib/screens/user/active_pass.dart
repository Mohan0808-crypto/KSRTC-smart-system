import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class ActivePassScreen extends StatefulWidget {
  final String? userId;
  
  const ActivePassScreen({
    super.key,
    this.userId,
  });

  @override
  State<ActivePassScreen> createState() => _ActivePassScreenState();
}

class _ActivePassScreenState extends State<ActivePassScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = false;
  List<Map<String, dynamic>> _activePasses = [];
  List<Map<String, dynamic>> _expiredPasses = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPasses();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload passes when returning to this screen (e.g., after logout/login)
    if (mounted) {
      _loadPasses();
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPasses() async {
    if (!mounted) return;
    
    setState(() => _isLoading = true);
    try {
      final result = await ApiService.get('/passes/my', requiresAuth: true);
      
      if (!mounted) return;
      
      if (result['success'] == true) {
        final passes = ((result['data'] as List?)?.map<Map<String, dynamic>>((p) {
          try {
            // Helper to safely convert to double
            double safeDouble(dynamic val) {
              if (val == null) return 0.0;
              if (val is double) return val;
              if (val is int) return val.toDouble();
              if (val is String) return double.tryParse(val) ?? 0.0;
              return 0.0;
            }
            
            return {
              'id': p['id'],
              'pass_type': p['pass_type']?.toString() ?? 'N/A',
              'origin': p['origin']?.toString() ?? 'Unknown',
              'destination': p['destination']?.toString() ?? 'Unknown',
              'distance': safeDouble(p['distance']),
              'amount': safeDouble(p['amount']),
              'start_date': p['start_date']?.toString() ?? p['purchase_date']?.toString() ?? 'N/A',
              'end_date': p['end_date']?.toString() ?? p['expiry_date']?.toString() ?? 'N/A',
              'full_name': p['full_name']?.toString() ?? 'N/A',
              'document_type': p['document_type']?.toString() ?? 'ID',
              'document_number': p['document_number']?.toString() ?? 'N/A',
              'is_approved': p['is_approved'] == 1 || p['is_approved'] == true || p['payment_status'] == 'completed',
              'payment_status': p['payment_status']?.toString() ?? 'pending',
            };
          } catch (e, stackTrace) {
            print('❌ Error parsing pass: $e');
            print('Stack trace: $stackTrace');
            print('Pass data: $p');
            return <String, dynamic>{};
          }
        }).cast<Map<String, dynamic>>().toList()) ?? <Map<String, dynamic>>[];
        
        // Separate active and expired
        final now = DateTime.now();
        final active = <Map<String, dynamic>>[];
        final expired = <Map<String, dynamic>>[];
        
        for (final pass in passes) {
          try {
            final endDate = DateTime.parse(pass['end_date'].toString());
            if (endDate.isAfter(now)) {
              active.add(pass);
            } else {
              expired.add(pass);
            }
          } catch (e) {
            active.add(pass);
          }
        }
        
        setState(() {
          _activePasses = active;
          _expiredPasses = expired;
        });
        
        print('✅ Loaded ${active.length} active, ${expired.length} expired passes');
      } else {
        print('❌ Failed to load passes: ${result['message'] ?? 'Unknown error'}');
      }
    } catch (e, stackTrace) {
      print('❌ Error loading passes: $e');
      print('Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to load passes. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null || dateStr == 'N/A') return 'N/A';
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  double _safeParseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🎫 My Passes', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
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
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.check_circle),
                  const SizedBox(width: 4),
                  Text('Active (${_activePasses.length})'),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error),
                  const SizedBox(width: 4),
                  Text('Expired (${_expiredPasses.length})'),
                ],
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildPassesList(_activePasses, isExpired: false),
                _buildPassesList(_expiredPasses, isExpired: true),
              ],
            ),
    );
  }

  Widget _buildPassesList(List<Map<String, dynamic>> passes, {required bool isExpired}) {
    if (passes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isExpired ? Icons.archive : Icons.card_travel,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(isExpired ? 'No expired passes' : 'No active passes'),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _loadPasses,
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadPasses,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: passes.length,
        itemBuilder: (context, index) {
          final pass = passes[index];
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Header with pass type and approval status
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.primaryColor.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            pass['pass_type'] ?? 'PASS',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primaryColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          '${pass['origin']} → ${pass['destination']}',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        // Amount Paid and Distance in header
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.orange[50],
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: Colors.orange[200]!),
                                              ),
                                              child: Text(
                                                '₹${_safeParseDouble(pass['amount']).toStringAsFixed(0)}',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.orange[700],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: Colors.purple[50],
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: Colors.purple[200]!),
                                              ),
                                              child: Text(
                                                '${_safeParseDouble(pass['distance']).toStringAsFixed(0)} km',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.purple[700],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (pass['is_approved'])
                                    Chip(
                                      label: const Text('✓ Govt Approved'),
                                      backgroundColor: Colors.green[100],
                                      labelStyle: const TextStyle(
                                        color: Colors.green,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    )
                                  else
                                    Chip(
                                      label: const Text('Pending'),
                                      backgroundColor: Colors.orange[100],
                                      labelStyle: const TextStyle(
                                        color: Colors.orange,
                                      ),
                                    ),
                                ],
                              ),
                              
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 12),
                              
                              // Pass holder information
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Pass Holder',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          pass['full_name'] ?? 'N/A',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Document Type',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          pass['document_type'] ?? 'N/A',
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 12),
                              
                              // Document number
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Document Number',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    pass['document_number'] ?? 'N/A',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 12),
                              
                              // Dates
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: _buildDateInfo(
                                      'Purchase Date',
                                      _formatDate(pass['start_date']),
                                      Icons.calendar_today,
                                      Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildDateInfo(
                                      'Expiry Date',
                                      _formatDate(pass['end_date']),
                                      Icons.event_busy,
                                      isExpired ? Colors.red : Colors.green,
                                    ),
                                  ),
                                ],
                              ),
                              
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 12),
                              
                              // Distance, Amount, and Amount Saved
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.purple[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.purple[200]!),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.location_on, size: 14, color: Colors.purple[700]),
                                              const SizedBox(width: 4),
                                              const Text('Distance', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${_safeParseDouble(pass['distance']).toStringAsFixed(1)} km',
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.purple),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.orange[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.orange[200]!),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.payment, size: 14, color: Colors.orange[700]),
                                              const SizedBox(width: 4),
                                              const Text('Amount', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '₹${_safeParseDouble(pass['amount']).toStringAsFixed(2)}',
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.orange),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.green[50],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.green[200]!),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(Icons.savings, size: 14, color: Colors.green[700]),
                                              const SizedBox(width: 4),
                                              const Text('Saved', style: TextStyle(fontSize: 12, color: Colors.grey)),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          const Text(
                                            '₹20',
                                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.green),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              
                              if (isExpired) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.red[50],
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.red[200]!),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(Icons.warning, color: Colors.red[700], size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'This pass has expired. Renew to continue using.',
                                          style: TextStyle(
                                            color: Colors.red[700],
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                );
  }

  Widget _buildDateInfo(String label, String date, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            date,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
