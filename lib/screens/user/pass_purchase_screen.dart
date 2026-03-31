import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/bus_provider.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import 'package:intl/intl.dart';
import 'dart:math' as math;

class PassPurchaseScreen extends StatefulWidget {
  const PassPurchaseScreen({super.key});

  @override
  State<PassPurchaseScreen> createState() => _PassPurchaseScreenState();
}

class _PassPurchaseScreenState extends State<PassPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _govIdNumberController = TextEditingController();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _upiNumberController = TextEditingController();
  final _cardNumberController = TextEditingController();
  final _netBankingNumberController = TextEditingController();

  String _selectedPassType = 'DAILY';
  String? _selectedOrigin;
  String? _selectedDestination;
  String _selectedPaymentMethod = 'UPI';
  String _selectedGovIdType = 'AADHAR';
  List<String> _filteredOrigins = [];
  List<String> _filteredDestinations = [];
  bool _showOriginSuggestions = false;
  bool _showDestinationSuggestions = false;

  bool _isLoadingRoutes = false;
  bool _isPurchasing = false;
  List<String> _allCities = [];

  double _calculatedFare = 0.0;
  double _distance = 0.0;
  DateTime? _validFrom;
  DateTime? _validUntil;

  final Map<String, int> _passDurations = {
    'DAILY': 1,
    'WEEKLY': 7,
    'MONTHLY': 30,
  };

  // Per-kilometer base rates by pass type
  final Map<String, double> _perKmRates = {
    'DAILY': 2.0, // ₹2 per km
    'WEEKLY': 1.5, // ₹1.5 per km
    'MONTHLY': 1.2, // ₹1.2 per km
  };

  final Map<String, String> _govIdLabels = {
    'AADHAR': 'Aadhar Card',
    'VOTER': 'Voter ID',
    'DL': 'Driving License',
  };

  @override
  void initState() {
    super.initState();
    _loadCities();
    _calculateDates();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _govIdNumberController.dispose();
    _originController.dispose();
    _destinationController.dispose();
    _upiNumberController.dispose();
    _cardNumberController.dispose();
    _netBankingNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadCities() async {
    try {
      final busProvider = Provider.of<BusProvider>(context, listen: false);
      await busProvider.fetchRoutes();

      // Extract unique cities from routes
      Set<String> cities = {};
      for (final route in busProvider.routes) {
        cities.add(route.origin);
        cities.add(route.destination);
      }

      setState(() {
        _allCities = cities.toList()..sort();
        _isLoadingRoutes = false;
      });
    } catch (e) {
      setState(() => _isLoadingRoutes = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load cities: $e')),
        );
      }
    }
  }

  void _filterOrigins(String value) {
    setState(() {
      if (value.isEmpty) {
        _filteredOrigins = [];
        _showOriginSuggestions = false;
      } else {
        _filteredOrigins = _allCities
            .where((city) => city.toLowerCase().contains(value.toLowerCase()))
            .toList();
        _showOriginSuggestions = _filteredOrigins.isNotEmpty;
      }
    });
  }

  void _filterDestinations(String value) {
    setState(() {
      if (value.isEmpty) {
        _filteredDestinations = [];
        _showDestinationSuggestions = false;
      } else {
        _filteredDestinations = _allCities
            .where((city) => city.toLowerCase().contains(value.toLowerCase()))
            .toList();
        _showDestinationSuggestions = _filteredDestinations.isNotEmpty;
      }
    });
  }

  void _calculateDates() {
    _validFrom = DateTime.now();
    _validUntil =
        _validFrom!.add(Duration(days: _passDurations[_selectedPassType]!));
  }

  void _calculateFare() {
    if (_selectedOrigin == null ||
        _selectedDestination == null ||
        _selectedOrigin == _selectedDestination) {
      setState(() {
        _calculatedFare = 0.0;
        _distance = 0.0;
      });
      return;
    }

    // Calculate simple distance (in a real app, use actual route distance)
    // For now, use a formula: base distance + character difference
    double baseDist = 50.0; // Base 50 km
    double charDist =
        (_selectedOrigin!.length + _selectedDestination!.length).toDouble();
    double totalKm = baseDist + (charDist * 2);

    final perKm = _perKmRates[_selectedPassType] ?? 1.5;
    // Final price: per-km rate × distance, then double as requested
    final fare = (totalKm * perKm) * 2.0;

    setState(() {
      _distance = double.parse(totalKm.toStringAsFixed(2));
      _calculatedFare = double.parse(fare.toStringAsFixed(0));
    });
  }

  Future<void> _purchasePass() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedOrigin == null || _selectedDestination == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select origin and destination')),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty ||
        _govIdNumberController.text.trim().length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter name and last 4 of Gov ID')),
      );
      return;
    }

    // Validate payment details based on selected method
    String? paymentValidationError;
    if (_selectedPaymentMethod == 'UPI' &&
        _upiNumberController.text.trim().isEmpty) {
      paymentValidationError = 'Please enter UPI ID';
    } else if (_selectedPaymentMethod == 'CARD' &&
        _cardNumberController.text.length < 16) {
      paymentValidationError = 'Please enter valid 16-digit card number';
    } else if (_selectedPaymentMethod == 'NET_BANKING' &&
        _netBankingNumberController.text.trim().isEmpty) {
      paymentValidationError = 'Please enter account number';
    }

    if (paymentValidationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(paymentValidationError)),
      );
      return;
    }

    setState(() => _isPurchasing = true);

    try {
      // Simulate payment processing with delay
      await _processPayment();

      // Call API to save the pass
      final response = await ApiService.purchasePass(
        passType: _selectedPassType,
        origin: _selectedOrigin!,
        destination: _selectedDestination!,
        amount: _calculatedFare,
        distance: _distance,
        startDate: _validFrom!.toIso8601String(),
        endDate: _validUntil!.toIso8601String(),
        paymentMethod: _selectedPaymentMethod,
        passengerName: _nameController.text.trim(),
        govtIdType: _selectedGovIdType,
        govtIdNumber: _govIdNumberController.text.trim(),
        govtIdLast4: _govIdNumberController.text.trim().length >= 4
            ? _govIdNumberController.text
                .trim()
                .substring(_govIdNumberController.text.trim().length - 4)
            : _govIdNumberController.text.trim(),
        transactionId: 'TXN${DateTime.now().millisecondsSinceEpoch}',
      );

      setState(() => _isPurchasing = false);

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pass purchased successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(response['message'] ?? 'Purchase failed')),
          );
        }
      }
    } catch (e) {
      setState(() => _isPurchasing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _processPayment() async {
    // Simulate payment processing based on selected method
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PaymentDialog(
        method: _selectedPaymentMethod,
        amount: _calculatedFare,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💳 Purchase Pass',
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
      ),
      body: _isLoadingRoutes
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildPassTypeSelector(),
                    const SizedBox(height: 24),
                    _buildPassengerInfoCard(),
                    const SizedBox(height: 24),
                    _buildJourneyDetailsCard(),
                    const SizedBox(height: 24),
                    _buildFareCard(),
                    const SizedBox(height: 24),
                    _buildPaymentMethodSelector(),
                    const SizedBox(height: 32),
                    _buildPurchaseButton(),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildPassTypeSelector() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Pass Type',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildPassTypeChip('DAILY', Icons.today)),
                const SizedBox(width: 12),
                Expanded(child: _buildPassTypeChip('WEEKLY', Icons.date_range)),
                const SizedBox(width: 12),
                Expanded(
                    child: _buildPassTypeChip('MONTHLY', Icons.calendar_month)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassTypeChip(String type, IconData icon) {
    final isSelected = _selectedPassType == type;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedPassType = type;
          _calculateDates();
          _calculateFare();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryColor : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey.shade600,
              size: 32,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Rate (per km)',
                    style: TextStyle(color: AppColors.textLight)),
                Text(
                  '₹${(_perKmRates[_selectedPassType] ?? 1.5).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Multiplier',
                    style: TextStyle(color: AppColors.textLight)),
                Text('×2 (Requested)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              type,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey.shade600,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPassengerInfoCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Passenger Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Please enter name' : null,
            ),
            const SizedBox(height: 16),
            const Text(
              'Government ID Type',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: ['AADHAR', 'VOTER', 'DL'].map((type) {
                return ChoiceChip(
                  label: Text(_govIdLabels[type]!),
                  selected: _selectedGovIdType == type,
                  onSelected: (selected) {
                    setState(() => _selectedGovIdType = type);
                  },
                  selectedColor: AppColors.primaryColor,
                  labelStyle: TextStyle(
                    color: _selectedGovIdType == type
                        ? Colors.white
                        : Colors.black,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _govIdNumberController,
              decoration: InputDecoration(
                labelText:
                    '${_govIdLabels[_selectedGovIdType]!} (Last 4 digits)',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.badge),
              ),
              keyboardType: TextInputType.number,
              maxLength: 4,
              validator: (v) => (v == null || v.trim().length < 4)
                  ? 'Enter last 4 digits'
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJourneyDetailsCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Journey Details',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // Origin field with autocomplete
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _originController,
                  decoration: InputDecoration(
                    labelText: 'From (Origin)',
                    border: const OutlineInputBorder(),
                    prefixIcon:
                        const Icon(Icons.location_on, color: Colors.green),
                    suffixIcon: _selectedOrigin != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _selectedOrigin = null;
                                _originController.clear();
                                _filteredOrigins = [];
                                _showOriginSuggestions = false;
                                _calculateFare();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    _filterOrigins(value);
                    if (_filteredOrigins.contains(value)) {
                      setState(() => _selectedOrigin = value);
                      _calculateFare();
                    }
                  },
                ),
                if (_showOriginSuggestions && _filteredOrigins.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _filteredOrigins.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(_filteredOrigins[index]),
                          onTap: () {
                            setState(() {
                              _selectedOrigin = _filteredOrigins[index];
                              _originController.text = _selectedOrigin!;
                              _showOriginSuggestions = false;
                              _calculateFare();
                            });
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Destination field with autocomplete
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _destinationController,
                  decoration: InputDecoration(
                    labelText: 'To (Destination)',
                    border: const OutlineInputBorder(),
                    prefixIcon:
                        const Icon(Icons.location_on, color: Colors.red),
                    suffixIcon: _selectedDestination != null
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              setState(() {
                                _selectedDestination = null;
                                _destinationController.clear();
                                _filteredDestinations = [];
                                _showDestinationSuggestions = false;
                                _calculateFare();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    _filterDestinations(value);
                    if (_filteredDestinations.contains(value)) {
                      setState(() => _selectedDestination = value);
                      _calculateFare();
                    }
                  },
                ),
                if (_showDestinationSuggestions &&
                    _filteredDestinations.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _filteredDestinations.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(_filteredDestinations[index]),
                          onTap: () {
                            setState(() {
                              _selectedDestination =
                                  _filteredDestinations[index];
                              _destinationController.text =
                                  _selectedDestination!;
                              _showDestinationSuggestions = false;
                              _calculateFare();
                            });
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFareCard() {
    return Card(
      elevation: 3,
      color: AppColors.primaryColor.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Selected Journey',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  (_selectedOrigin != null && _selectedDestination != null)
                      ? '$_selectedOrigin → $_selectedDestination'
                      : '-',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Pass Validity',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                Text(
                  '${_passDurations[_selectedPassType]} days',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Valid From',
                    style: TextStyle(color: AppColors.textLight)),
                Text(
                  _validFrom != null
                      ? DateFormat('dd MMM yyyy').format(_validFrom!)
                      : '-',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Valid Until',
                    style: TextStyle(color: AppColors.textLight)),
                Text(
                  _validUntil != null
                      ? DateFormat('dd MMM yyyy').format(_validUntil!)
                      : '-',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Distance',
                    style: TextStyle(color: AppColors.textLight)),
                Text(
                  '${_distance.toStringAsFixed(2)} km',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Rate (per km)',
                    style: TextStyle(color: AppColors.textLight)),
                Text(
                  '₹${(_perKmRates[_selectedPassType] ?? 1.5).toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Multiplier',
                    style: TextStyle(color: AppColors.textLight)),
                Text('×2 (Applied)',
                    style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total Fare',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '₹${_calculatedFare.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodSelector() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Method',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPaymentOption('UPI', Icons.qr_code_2, 'UPI / BHIM'),
            if (_selectedPaymentMethod == 'UPI') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _upiNumberController,
                decoration: const InputDecoration(
                  labelText: 'UPI ID (e.g., name@upi)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance_wallet),
                ),
                validator: (v) {
                  if (_selectedPaymentMethod == 'UPI' &&
                      (v == null || v.trim().isEmpty)) {
                    return 'Please enter UPI ID';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 12),
            _buildPaymentOption(
                'CARD', Icons.credit_card, 'Credit / Debit Card'),
            if (_selectedPaymentMethod == 'CARD') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _cardNumberController,
                decoration: const InputDecoration(
                  labelText: 'Card Number (16 digits)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.credit_card),
                ),
                keyboardType: TextInputType.number,
                maxLength: 16,
                validator: (v) {
                  if (_selectedPaymentMethod == 'CARD' &&
                      (v == null || v.length < 16)) {
                    return 'Please enter 16 digit card number';
                  }
                  return null;
                },
              ),
            ],
            const SizedBox(height: 12),
            _buildPaymentOption(
                'NET_BANKING', Icons.account_balance, 'Net Banking'),
            if (_selectedPaymentMethod == 'NET_BANKING') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _netBankingNumberController,
                decoration: const InputDecoration(
                  labelText: 'Account Number',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.account_balance),
                ),
                validator: (v) {
                  if (_selectedPaymentMethod == 'NET_BANKING' &&
                      (v == null || v.trim().isEmpty)) {
                    return 'Please enter account number';
                  }
                  return null;
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentOption(String method, IconData icon, String label) {
    final isSelected = _selectedPaymentMethod == method;
    return InkWell(
      onTap: () => setState(() => _selectedPaymentMethod = method),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryColor.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? AppColors.primaryColor : Colors.grey.shade600,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.primaryColor : Colors.black87,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: AppColors.primaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildPurchaseButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isPurchasing || _calculatedFare == 0 ? null : _purchasePass,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: _isPurchasing
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Colors.white, strokeWidth: 2),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.shopping_cart, size: 24),
                  const SizedBox(width: 12),
                  Text(
                    'Purchase for ₹${_calculatedFare.toStringAsFixed(0)}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
      ),
    );
  }
}

// Payment Dialog Widget for simulating payment processing
class PaymentDialog extends StatefulWidget {
  final String method;
  final double amount;

  const PaymentDialog({
    super.key,
    required this.method,
    required this.amount,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  bool _isProcessing = true;
  bool _paymentSuccess = false;

  @override
  void initState() {
    super.initState();
    _simulatePayment();
  }

  Future<void> _simulatePayment() async {
    // Simulate payment processing delay (2-3 seconds)
    await Future.delayed(const Duration(seconds: 2));

    // Simulate 95% success rate (can be adjusted)
    final random = math.Random();
    _paymentSuccess = random.nextDouble() < 0.95;

    if (mounted) {
      setState(() => _isProcessing = false);

      // Auto-close on success after 1.5 seconds
      if (_paymentSuccess) {
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) {
          Navigator.pop(context, true);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isProcessing)
              Column(
                children: [
                  const SizedBox(
                    width: 60,
                    height: 60,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppColors.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Processing Payment',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'via ${_getPaymentMethodLabel(widget.method)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '₹${widget.amount.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryColor,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Please do not close this window...',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              )
            else if (_paymentSuccess)
              Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle,
                      size: 50,
                      color: Colors.green,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Payment Successful!',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '₹${widget.amount.toStringAsFixed(0)} via ${_getPaymentMethodLabel(widget.method)}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Closing in 1.5 seconds...',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                          fontStyle: FontStyle.italic,
                        ),
                  ),
                ],
              )
            else
              Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.cancel,
                      size: 50,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Payment Failed!',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Please try again or use another payment method',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryColor,
                      ),
                      child: const Text('Retry'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _getPaymentMethodLabel(String method) {
    switch (method) {
      case 'UPI':
        return 'UPI/BHIM';
      case 'CARD':
        return 'Credit/Debit Card';
      case 'NET_BANKING':
        return 'Net Banking';
      default:
        return method;
    }
  }
}
