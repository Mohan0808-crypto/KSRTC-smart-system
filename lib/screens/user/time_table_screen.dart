import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';

class TimeTableScreen extends StatefulWidget {
  const TimeTableScreen({super.key});

  @override
  State<TimeTableScreen> createState() => _TimeTableScreenState();
}

class _TimeTableScreenState extends State<TimeTableScreen> {
  final TextEditingController _originController = TextEditingController();
  final TextEditingController _destinationController = TextEditingController();
  final FocusNode _originFocusNode = FocusNode();
  final FocusNode _destinationFocusNode = FocusNode();

  List<String> _allLocations = [];
  List<String> _filteredOrigins = [];
  List<String> _filteredDestinations = [];
  bool _showOriginList = false;
  bool _showDestinationList = false;
  String? _selectedOrigin;
  String? _selectedDestination;

  List<dynamic> _schedules = [];
  List<dynamic> _allSchedules = []; // Store all schedules for filtering
  bool _isLoading = false;
  String? _error;

  // Filter options
  String _busTypeFilter = 'ALL'; // ALL, NORMAL, EXPRESS
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  final bool _showFilterDialog = false;

  @override
  void initState() {
    super.initState();
    _loadLocations();
    _setupFocusListeners();
    _setupTextListeners();
  }

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _originFocusNode.dispose();
    _destinationFocusNode.dispose();
    super.dispose();
  }

  void _setupFocusListeners() {
    _originFocusNode.addListener(_onOriginFocusChanged);
    _destinationFocusNode.addListener(_onDestinationFocusChanged);
  }

  void _setupTextListeners() {
    _originController.addListener(_onOriginChanged);
    _destinationController.addListener(_onDestinationChanged);
  }

  void _onOriginFocusChanged() {
    if (_originFocusNode.hasFocus) {
      setState(() {
        _showOriginList = true;
        if (_originController.text.isEmpty) {
          _filteredOrigins = List.from(_allLocations);
        }
      });
    }
  }

  void _onDestinationFocusChanged() {
    if (_destinationFocusNode.hasFocus) {
      setState(() {
        _showDestinationList = true;
        if (_destinationController.text.isEmpty) {
          _filteredDestinations = List.from(_allLocations);
        }
      });
    }
  }

  void _onOriginChanged() {
    final query = _originController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredOrigins = List.from(_allLocations);
      } else {
        _filteredOrigins = _allLocations
            .where((location) => location.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  void _onDestinationChanged() {
    final query = _destinationController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredDestinations = List.from(_allLocations);
      } else {
        _filteredDestinations = _allLocations
            .where((location) => location.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  Future<void> _loadLocations() async {
    try {
      final result = await ApiService.get('/routes', requiresAuth: true);
      if (result['success'] == true) {
        final routes = result['data'] as List<dynamic>;
        final locations = <String>{};
        for (var route in routes) {
          if (route['origin'] != null) locations.add(route['origin']);
          if (route['destination'] != null) locations.add(route['destination']);
        }
        setState(() {
          _allLocations = locations.toList()..sort();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading locations: $e')),
        );
      }
    }
  }

  Future<void> _searchBuses() async {
    if (_selectedOrigin == null || _selectedDestination == null) {
      setState(() {
        _error = 'Please select both origin and destination';
      });
      return;
    }

    if (_selectedOrigin == _selectedDestination) {
      setState(() {
        _error = 'Origin and destination cannot be the same';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _schedules = [];
      _allSchedules = [];
      // Clear date and bus type filters when searching
      _selectedDate = null;
      _busTypeFilter = 'ALL';
      // Set time to current time if not already selected
      if (_selectedTime == null) {
        final now = TimeOfDay.now();
        _selectedTime = now;
      }
    });

    try {
      String endpoint =
          '/buses?origin=$_selectedOrigin&destination=$_selectedDestination';

      print('Searching buses: $endpoint');
      final result = await ApiService.get(endpoint, requiresAuth: true);

      if (result['success'] == true) {
        final buses = result['data'] as List<dynamic>;
        print('Found ${buses.length} buses');

        setState(() {
          _allSchedules = buses;
          _applyFilters();
          _isLoading = false;
          if (_schedules.isEmpty) {
            // Check if it's after operating hours
            final now = TimeOfDay.now();
            final currentMinutes = now.hour * 60 + now.minute;
            const endTime = 23 * 60; // 11 PM
            const startTime = 4 * 60 + 30; // 4:30 AM

            if (currentMinutes > endTime) {
              _error =
                  'Bus service has ended for today (last bus at 11:00 PM). Service resumes at 4:30 AM tomorrow.';
            } else if (currentMinutes < startTime) {
              _error =
                  'Bus service has not started yet. Service starts at 4:30 AM.';
            } else {
              _error =
                  'No buses found for this route. Try different locations.';
            }
          }
        });
      } else {
        setState(() {
          _isLoading = false;
          _error = result['message'] ?? 'Failed to search buses';
        });
      }
    } catch (e) {
      print('❌ Search Error: $e');
      setState(() {
        _isLoading = false;
        _error = 'Error: $e';
      });
    }
  }

  void _applyFilters() {
    List<dynamic> filtered = List.from(_allSchedules);
    print('Filtering ${filtered.length} buses');

    // Filter by bus type
    if (_busTypeFilter != 'ALL') {
      filtered = filtered.where((bus) {
        final busType = (bus['bus_type'] ?? '').toString().toUpperCase();
        return busType == _busTypeFilter;
      }).toList();
    }

    // Filter by date (check if bus runs on selected day)
    if (_selectedDate != null) {
      final weekday = [
        'Mon',
        'Tue',
        'Wed',
        'Thu',
        'Fri',
        'Sat',
        'Sun'
      ][_selectedDate!.weekday - 1];

      filtered = filtered.where((bus) {
        final daysOfWeek = (bus['days_of_week'] ?? '').toString();
        return daysOfWeek.contains(weekday);
      }).toList();
    }

    // Filter by time - show buses from selected time onwards (or current time)
    if (_selectedTime != null) {
      final selectedMinutes = _selectedTime!.hour * 60 + _selectedTime!.minute;

      filtered = filtered.where((bus) {
        final time = bus['departure_time'];
        if (time == null) return false;
        final timeStr = time.toString();
        if (timeStr.isEmpty) return false;
        final parts = timeStr.split(':');
        if (parts.length < 2) return false;
        final hour = int.tryParse(parts[0]);
        final minute = int.tryParse(parts[1]);
        if (hour == null || minute == null) return false;

        final busMinutes = hour * 60 + minute;
        return busMinutes >= selectedMinutes;
      }).toList();
    }

    print('Final: ${filtered.length} buses');
    setState(() {
      _schedules = filtered;
    });
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF9C3274),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _applyFilters();
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF9C3274),
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _applyFilters();
      });
    }
  }

  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Filter Options',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Bus Type Filter
                  const Text(
                    'Bus Type',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _busTypeFilter == 'ALL',
                        onSelected: (selected) {
                          setModalState(() {
                            setState(() {
                              _busTypeFilter = 'ALL';
                              _applyFilters();
                            });
                          });
                        },
                        selectedColor: const Color(0xFF9C3274),
                        labelStyle: TextStyle(
                          color: _busTypeFilter == 'ALL'
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Regular'),
                        selected: _busTypeFilter == 'NORMAL',
                        onSelected: (selected) {
                          setModalState(() {
                            setState(() {
                              _busTypeFilter = 'NORMAL';
                              _applyFilters();
                            });
                          });
                        },
                        selectedColor: const Color(0xFF9C3274),
                        labelStyle: TextStyle(
                          color: _busTypeFilter == 'NORMAL'
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Express'),
                        selected: _busTypeFilter == 'EXPRESS',
                        onSelected: (selected) {
                          setModalState(() {
                            setState(() {
                              _busTypeFilter = 'EXPRESS';
                              _applyFilters();
                            });
                          });
                        },
                        selectedColor: const Color(0xFF9C3274),
                        labelStyle: TextStyle(
                          color: _busTypeFilter == 'EXPRESS'
                              ? Colors.white
                              : Colors.black,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Date Filter
                  const Text(
                    'Travel Date',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await _selectDate();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      side: const BorderSide(color: Color(0xFF9C3274)),
                    ),
                    icon: const Icon(Icons.calendar_today,
                        color: Color(0xFF9C3274)),
                    label: Text(
                      _selectedDate == null
                          ? 'Select Date'
                          : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                      style: const TextStyle(color: Color(0xFF9C3274)),
                    ),
                  ),

                  if (_selectedDate != null) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        setModalState(() {
                          setState(() {
                            _selectedDate = null;
                            _applyFilters();
                          });
                        });
                      },
                      icon: const Icon(Icons.clear, size: 18),
                      label: const Text('Clear Date'),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Time Filter
                  const Text(
                    'Departure Time',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await _selectTime();
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 16),
                      side: const BorderSide(color: Color(0xFF9C3274)),
                    ),
                    icon:
                        const Icon(Icons.access_time, color: Color(0xFF9C3274)),
                    label: Text(
                      _selectedTime == null
                          ? 'Select Time'
                          : '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Color(0xFF9C3274)),
                    ),
                  ),

                  if (_selectedTime != null) ...[
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: () {
                        setModalState(() {
                          setState(() {
                            _selectedTime = null;
                            _applyFilters();
                          });
                        });
                      },
                      icon: const Icon(Icons.clear, size: 18),
                      label: const Text('Clear Time'),
                    ),
                  ],

                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🕐 Time Table',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        centerTitle: true,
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: const CircleAvatar(
              backgroundColor: AppColors.secondaryColor,
              child: Text('SOS',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // White card container
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    spreadRadius: 2,
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Origin and Destination with connecting line
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left side - Icons with connecting line
                      Column(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on,
                                color: Colors.white, size: 20),
                          ),
                          Container(
                            width: 2,
                            height: 60,
                            color: Colors.grey[300],
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            child: const Center(
                              child: Text(':',
                                  style: TextStyle(
                                      color: Colors.grey, fontSize: 16)),
                            ),
                          ),
                          Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.location_on,
                                color: Colors.white, size: 20),
                          ),
                        ],
                      ),

                      const SizedBox(width: 16),

                      // Right side - Text fields
                      Expanded(
                        child: Column(
                          children: [
                            // Origin field
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showOriginList = true;
                                  if (_originController.text.isEmpty) {
                                    _filteredOrigins = List.from(_allLocations);
                                  }
                                });
                              },
                              child: TextField(
                                controller: _originController,
                                focusNode: _originFocusNode,
                                decoration: InputDecoration(
                                  hintText: 'Enter Origin',
                                  hintStyle: TextStyle(
                                      color: Colors.grey[400], fontSize: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                        color: Colors.teal, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // Destination field
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showDestinationList = true;
                                  if (_destinationController.text.isEmpty) {
                                    _filteredDestinations =
                                        List.from(_allLocations);
                                  }
                                });
                              },
                              child: TextField(
                                controller: _destinationController,
                                focusNode: _destinationFocusNode,
                                decoration: InputDecoration(
                                  hintText: 'Enter Destination',
                                  hintStyle: TextStyle(
                                      color: Colors.grey[400], fontSize: 16),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide:
                                        BorderSide(color: Colors.grey[300]!),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                        color: Colors.teal, width: 2),
                                  ),
                                  filled: true,
                                  fillColor: Colors.grey[50],
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 12),

                      // Swap button
                      Container(
                        width: 40,
                        height: 120,
                        alignment: Alignment.center,
                        child: IconButton(
                          onPressed: () {
                            // Swap origin and destination
                            final temp = _originController.text;
                            _originController.text =
                                _destinationController.text;
                            _destinationController.text = temp;

                            final tempSelected = _selectedOrigin;
                            _selectedOrigin = _selectedDestination;
                            _selectedDestination = tempSelected;

                            setState(() {});
                          },
                          icon: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Colors.teal,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.swap_vert,
                                color: Colors.white, size: 24),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Date and Time Selection
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _selectDate,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(
                              color: _selectedDate != null
                                  ? const Color(0xFF9C3274)
                                  : Colors.grey,
                              width: _selectedDate != null ? 2 : 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            backgroundColor: _selectedDate != null
                                ? const Color(0xFF9C3274).withOpacity(0.1)
                                : null,
                          ),
                          icon: Icon(
                            Icons.calendar_today,
                            color: _selectedDate != null
                                ? const Color(0xFF9C3274)
                                : Colors.grey,
                            size: 18,
                          ),
                          label: Text(
                            _selectedDate == null
                                ? 'Any Date'
                                : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                            style: TextStyle(
                              color: _selectedDate != null
                                  ? const Color(0xFF9C3274)
                                  : Colors.grey,
                              fontSize: 13,
                              fontWeight: _selectedDate != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _selectTime,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(
                              color: _selectedTime != null
                                  ? const Color(0xFF9C3274)
                                  : Colors.grey,
                              width: _selectedTime != null ? 2 : 1,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            backgroundColor: _selectedTime != null
                                ? const Color(0xFF9C3274).withOpacity(0.1)
                                : null,
                          ),
                          icon: Icon(
                            Icons.access_time,
                            color: _selectedTime != null
                                ? const Color(0xFF9C3274)
                                : Colors.grey,
                            size: 18,
                          ),
                          label: Text(
                            _selectedTime == null
                                ? 'Any Time'
                                : '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
                            style: TextStyle(
                              color: _selectedTime != null
                                  ? const Color(0xFF9C3274)
                                  : Colors.grey,
                              fontSize: 13,
                              fontWeight: _selectedTime != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // Filter and Search buttons
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: OutlinedButton.icon(
                          onPressed: _showFilterOptions,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Colors.grey[400]!),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: Stack(
                            children: [
                              Icon(Icons.filter_list,
                                  color: Colors.grey[600], size: 20),
                              if (_busTypeFilter != 'ALL' ||
                                  _selectedDate != null ||
                                  _selectedTime != null)
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          label: Text(
                            'Filter',
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 1,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _searchBuses,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE91E63),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            elevation: 0,
                          ),
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.search,
                                  color: Colors.white, size: 20),
                          label: Text(
                            _isLoading ? 'Searching...' : 'Search',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Location dropdowns
            if (_filteredOrigins.isNotEmpty && _showOriginList)
              Container(
                margin: const EdgeInsets.only(top: 12),
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal[50],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Select Origin Location (${_filteredOrigins.length})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() {
                                _showOriginList = false;
                                _filteredOrigins = [];
                              });
                              _originFocusNode.unfocus();
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _filteredOrigins.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: Colors.grey[200]),
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.location_on,
                                color: Colors.teal, size: 22),
                            title: Text(
                              _filteredOrigins[index],
                              style: const TextStyle(fontSize: 15),
                            ),
                            onTap: () {
                              _originController.text = _filteredOrigins[index];
                              _selectedOrigin = _filteredOrigins[index];
                              setState(() {
                                _showOriginList = false;
                                _filteredOrigins = [];
                              });
                              _originFocusNode.unfocus();
                            },
                            hoverColor: Colors.teal[50],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            if (_filteredDestinations.isNotEmpty && _showDestinationList)
              Container(
                margin: const EdgeInsets.only(top: 12),
                constraints: const BoxConstraints(maxHeight: 300),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey[300]!),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.teal[50],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(12),
                          topRight: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Select Destination Location (${_filteredDestinations.length})',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 20),
                            onPressed: () {
                              setState(() {
                                _showDestinationList = false;
                                _filteredDestinations = [];
                              });
                              _destinationFocusNode.unfocus();
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _filteredDestinations.length,
                        separatorBuilder: (context, index) =>
                            Divider(height: 1, color: Colors.grey[200]),
                        itemBuilder: (context, index) {
                          return ListTile(
                            leading: const Icon(Icons.location_on,
                                color: Colors.teal, size: 22),
                            title: Text(
                              _filteredDestinations[index],
                              style: const TextStyle(fontSize: 15),
                            ),
                            onTap: () {
                              _destinationController.text =
                                  _filteredDestinations[index];
                              _selectedDestination =
                                  _filteredDestinations[index];
                              setState(() {
                                _showDestinationList = false;
                                _filteredDestinations = [];
                              });
                              _destinationFocusNode.unfocus();
                            },
                            hoverColor: Colors.teal[50],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 24),

            // Active time filter display
            if (_selectedTime != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  border: Border.all(color: Colors.blue[200]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.access_time, color: Colors.blue[700], size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Showing buses from ${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')} onwards',
                        style: TextStyle(color: Colors.blue[900], fontSize: 14),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedTime = null;
                          _applyFilters();
                        });
                      },
                      icon: const Icon(Icons.clear, size: 18),
                      label: const Text('Show All'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.blue[700],
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                      ),
                    ),
                  ],
                ),
              ),

            // Error Message
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  border: Border.all(color: Colors.red[200]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _error!,
                  style: TextStyle(color: Colors.red[900]),
                ),
              ),

            const SizedBox(height: 16),

            // Buses List
            if (_schedules.isNotEmpty) ...[
              const Text(
                'Available Buses',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _schedules.length,
                itemBuilder: (context, index) =>
                    _buildBusCard(_schedules[index]),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBusCard(dynamic schedule) {
    final stops = schedule['stops'] as List<dynamic>?;
    final departureTime = schedule['departure_time'] as String? ?? 'N/A';
    final arrivalTime = schedule['arrival_time'] as String? ?? 'N/A';
    final displayDepartureTime = departureTime.length >= 5
        ? departureTime.substring(0, 5)
        : departureTime;
    final displayArrivalTime =
        arrivalTime.length >= 5 ? arrivalTime.substring(0, 5) : arrivalTime;
    final busType = schedule['bus_type'] ?? 'NORMAL';
    final distance = schedule['distance'] ?? 0;
    final duration = schedule['estimated_duration'] ?? 0;

    // Calculate crowdedness based on time of day
    String crowdedness = 'Low';
    Color crowdColor = Colors.green;
    if (departureTime != 'N/A' && departureTime.isNotEmpty) {
      try {
        final hour = int.parse(departureTime.split(':')[0]);
        if ((hour >= 7 && hour <= 10) || (hour >= 17 && hour <= 20)) {
          crowdedness = 'High';
          crowdColor = Colors.red;
        } else if ((hour >= 6 && hour < 7) ||
            (hour >= 10 && hour < 12) ||
            (hour >= 16 && hour < 17)) {
          crowdedness = 'Medium';
          crowdColor = Colors.orange;
        }
      } catch (e) {
        // Keep default if parsing fails
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.teal,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    schedule['bus_number'] ?? 'N/A',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: busType == 'EXPRESS'
                        ? Colors.purple[100]
                        : Colors.amber[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          busType == 'EXPRESS' ? Colors.purple : Colors.amber,
                    ),
                  ),
                  child: Text(
                    busType,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: crowdColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: crowdColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.people, size: 12, color: crowdColor),
                      const SizedBox(width: 4),
                      Text(
                        crowdedness,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: crowdColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Journey Details
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Icon(Icons.access_time,
                          size: 20, color: Colors.teal),
                      const SizedBox(height: 4),
                      Text(
                        displayDepartureTime,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                      const Text('Departure',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  Column(
                    children: [
                      const Icon(Icons.access_time_filled,
                          size: 20, color: Colors.orange),
                      const SizedBox(height: 4),
                      Text(
                        displayArrivalTime,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                      const Text('Arrival',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  Column(
                    children: [
                      const Icon(Icons.timer, size: 20, color: Colors.purple),
                      const SizedBox(height: 4),
                      Text(
                        _formatDurationDisplay(duration),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.purple,
                        ),
                      ),
                      const Text('Duration',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                  Column(
                    children: [
                      const Icon(Icons.route, size: 20, color: Colors.blue),
                      const SizedBox(height: 4),
                      Text(
                        '${distance}km',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const Text('Distance',
                          style: TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.person, size: 18, color: Colors.grey),
                const SizedBox(width: 6),
                Text(
                  'Driver: ${schedule['driver_name'] ?? 'N/A'}',
                  style: const TextStyle(fontSize: 13, color: Colors.black87),
                ),
              ],
            ),
            if (schedule['route_id'] != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.route, size: 18, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Route: ${schedule['route_id']} - ${schedule['route_name'] ?? ''}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
            if (stops != null && stops.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    busType == 'EXPRESS' ? Icons.flash_on : Icons.location_on,
                    size: 16,
                    color: busType == 'EXPRESS' ? Colors.purple : Colors.teal,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    busType == 'EXPRESS'
                        ? 'Express Stops'
                        : 'All Stops & Timings',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color:
                          busType == 'EXPRESS' ? Colors.purple : Colors.black87,
                    ),
                  ),
                  const Spacer(),
                  if (busType == 'EXPRESS')
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.purple[50],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${stops.length} stops only',
                        style:
                            const TextStyle(fontSize: 10, color: Colors.purple),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ...() {
                List<Widget> stopWidgets = [];
                for (int index = 0; index < stops.length; index++) {
                  final stop = stops[index];
                  final stopName = stop['stopName'] ?? '';
                  final minutesFromOrigin =
                      stop['estimatedMinutesFromOrigin'] ?? 0;
                  final arrivalTime =
                      _calculateArrivalTime(departureTime, minutesFromOrigin);
                  final isFirst = index == 0;
                  final isLast = index == stops.length - 1;

                  // Add stop card
                  stopWidgets.add(
                    Padding(
                      padding: const EdgeInsets.only(
                          left: 8, right: 8, top: 4, bottom: 4),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Column(
                              children: [
                                if (!isFirst)
                                  Container(
                                    width: 2,
                                    height: 8,
                                    color: busType == 'EXPRESS'
                                        ? Colors.purple[200]
                                        : Colors.teal[200],
                                  ),
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: isFirst || isLast
                                        ? (busType == 'EXPRESS'
                                            ? Colors.purple
                                            : Colors.teal)
                                        : Colors.white,
                                    border: Border.all(
                                      color: busType == 'EXPRESS'
                                          ? Colors.purple
                                          : Colors.teal,
                                      width: 2,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                if (!isLast)
                                  Container(
                                    width: 2,
                                    height: 12,
                                    color: busType == 'EXPRESS'
                                        ? Colors.purple[200]
                                        : Colors.teal[200],
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isFirst || isLast
                                    ? (busType == 'EXPRESS'
                                        ? Colors.purple[50]
                                        : Colors.teal[50])
                                    : Colors.grey[50],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isFirst || isLast
                                      ? (busType == 'EXPRESS'
                                          ? Colors.purple.withOpacity(0.3)
                                          : Colors.teal.withOpacity(0.3))
                                      : Colors.grey.withOpacity(0.2),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          stopName,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: isFirst || isLast
                                                ? FontWeight.bold
                                                : FontWeight.w500,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        if (isFirst)
                                          const Text(
                                            'Departure Point',
                                            style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey),
                                          )
                                        else if (isLast)
                                          const Text(
                                            'Final Stop',
                                            style: TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        arrivalTime,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: busType == 'EXPRESS'
                                              ? Colors.purple
                                              : Colors.teal,
                                        ),
                                      ),
                                      if (minutesFromOrigin > 0)
                                        Text(
                                          _formatDuration(minutesFromOrigin),
                                          style: const TextStyle(
                                              fontSize: 10, color: Colors.grey),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );

                  // Add travel info between stops
                  if (!isLast && index < stops.length - 1) {
                    final nextStop = stops[index + 1];
                    final nextMinutes =
                        nextStop['estimatedMinutesFromOrigin'] ?? 0;
                    final travelTime = nextMinutes - minutesFromOrigin;
                    final travelDistance = ((travelTime / 60.0) * 40)
                        .toStringAsFixed(1); // Approximate: 40 km/h average

                    // Format travel time in hours and minutes
                    String formattedTravelTime;
                    if (travelTime < 60) {
                      formattedTravelTime = '${travelTime}m';
                    } else {
                      final hours = travelTime ~/ 60;
                      final mins = travelTime % 60;
                      if (mins == 0) {
                        formattedTravelTime = '${hours}h';
                      } else {
                        formattedTravelTime = '${hours}h ${mins}m';
                      }
                    }

                    stopWidgets.add(
                      Padding(
                        padding:
                            const EdgeInsets.only(left: 20, top: 2, bottom: 2),
                        child: Row(
                          children: [
                            Container(
                              width: 2,
                              height: 30,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    (busType == 'EXPRESS'
                                        ? Colors.purple[200]
                                        : Colors.teal[200])!,
                                    (busType == 'EXPRESS'
                                        ? Colors.purple[100]
                                        : Colors.teal[100])!,
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey[300]!),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.directions_bus,
                                    size: 12,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    formattedTravelTime,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.route,
                                    size: 12,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$travelDistance km',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w500,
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
                }
                return stopWidgets;
              }(),
            ],
          ],
        ),
      ),
    );
  }

  String _calculateArrivalTime(String departureTime, int minutesToAdd) {
    try {
      final parts = departureTime.split(':');
      if (parts.length < 2) return '--:--';

      final hours = int.parse(parts[0]);
      final minutes = int.parse(parts[1]);

      final totalMinutes = hours * 60 + minutes + minutesToAdd;
      final arrivalHours = (totalMinutes ~/ 60) % 24;
      final arrivalMinutes = totalMinutes % 60;

      return '${arrivalHours.toString().padLeft(2, '0')}:${arrivalMinutes.toString().padLeft(2, '0')}';
    } catch (e) {
      return '--:--';
    }
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return 'in $minutes min';
    } else {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      if (mins == 0) {
        return 'in ${hours}h';
      }
      return 'in ${hours}h ${mins}m';
    }
  }

  String _formatDurationDisplay(int minutes) {
    if (minutes < 60) {
      return '${minutes}m';
    } else {
      final hours = minutes ~/ 60;
      final mins = minutes % 60;
      if (mins == 0) {
        return '${hours}h';
      }
      return '${hours}h ${mins}m';
    }
  }
}
