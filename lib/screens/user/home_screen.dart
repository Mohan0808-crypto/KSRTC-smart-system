import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../utils/app_colors.dart';
import 'improved_journey_planner_screen.dart';
import 'nearby_stops_screen.dart';
import 'fare_calculator_screen.dart';
import 'pass_management_screen.dart';
import 'track_live_route_screen.dart';
import 'enhanced_track_bus_screen.dart';
import 'feedback_screen.dart';
import 'contact_us_screen.dart';
import 'time_table_screen.dart';
import 'user_profile_screen.dart';
import 'chatbot_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  MapController? _mapController;
  bool _isLoadingLocation = true;
  bool _locationRequestInFlight = false;
  bool _showWelcomeAnimation = false;
  late AnimationController _welcomeController;
  late AnimationController _pulseController;
  late AnimationController _shimmerController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _slideAnimation;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    WidgetsBinding.instance.addObserver(this);

    // Initialize animations
    _welcomeController = AnimationController(
      duration: const Duration(milliseconds: 3500),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _welcomeController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _welcomeController,
        curve: const Interval(0.0, 0.8, curve: Curves.elasticOut),
      ),
    );

    _slideAnimation = Tween<double>(begin: 50.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _welcomeController,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndShowWelcomeAnimation();
      _initializeLocation();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _welcomeController.dispose();
    _pulseController.dispose();
    _shimmerController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _checkAndShowWelcomeAnimation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final shouldShow = prefs.getBool('show_login_animation') ?? false;

      if (shouldShow && mounted) {
        setState(() => _showWelcomeAnimation = true);
        await prefs.remove('show_login_animation');

        _welcomeController.forward();

        // Auto-dismiss after 5 seconds
        Future.delayed(const Duration(milliseconds: 4000), () {
          if (mounted) {
            setState(() => _showWelcomeAnimation = false);
          }
        });
      }
    } catch (e) {
      debugPrint('Error showing welcome animation: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handle app lifecycle changes if needed
  }

  Future<void> _initializeLocation() async {
    if (!mounted || _locationRequestInFlight) return;
    _locationRequestInFlight = true;

    final messenger = ScaffoldMessenger.maybeOf(context);

    setState(() {
      _isLoadingLocation = true;
    });

    try {
      final locationProvider =
          Provider.of<LocationProvider>(context, listen: false);

      // Request location with retry (prefer GPS where available)
      final position = await locationProvider
          .getCurrentLocation(
            useGPS: true,
            allowApproximate: true,
          )
          .timeout(const Duration(seconds: 14), onTimeout: () => null);

      if (mounted) {
        setState(() => _isLoadingLocation = false);
        final fallbackLat = locationProvider.currentLatitude;
        final fallbackLng = locationProvider.currentLongitude;
        if (position == null) {
          if (fallbackLat != null && fallbackLng != null) {
            _moveMapToLocation(fallbackLat, fallbackLng);
            final fallbackAccuracy =
                locationProvider.currentPosition?.accuracy ?? 0;
            messenger?.showSnackBar(
              SnackBar(
                content: Text(
                  'Using best available location (±${fallbackAccuracy.toStringAsFixed(0)}m).',
                ),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          } else {
            messenger?.showSnackBar(
              const SnackBar(
                content: Text(
                  'Could not fetch your current location. Please allow browser location permission and tap My Location.',
                ),
                backgroundColor: Colors.red,
                duration: Duration(seconds: 4),
              ),
            );
          }
        } else {
          _moveMapToLocation(position.latitude, position.longitude);
          if (position.accuracy > 3000) {
            messenger?.showSnackBar(
              SnackBar(
                content: Text(
                  'Showing approximate location (±${position.accuracy.toStringAsFixed(0)}m).',
                ),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 3),
              ),
            );
          }
        }
        _loadNearbyDepots();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });
        final message = e
            .toString()
            .replaceFirst('Exception:', '')
            .trim();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(
              message.isNotEmpty
                  ? message
                  : 'Precise location unavailable. Please try again outdoors or on mobile GPS.',
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      _locationRequestInFlight = false;
      if (mounted && _isLoadingLocation) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  Future<void> _loadNearbyDepots() async {
    // Depots loading is handled directly in the map widget now
    // This method can be removed or left for future enhancements
  }

  void _moveMapToLocation(double lat, double lng) {
    if (_mapController == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _mapController!.move(LatLng(lat, lng), 14);
    });
  }

  Future<void> _openFullScreenMap(double lat, double lng) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenMapView(
          initialLat: lat,
          initialLng: lng,
        ),
      ),
    );
  }

  Future<void> _openChatbot() async {
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const ChatbotScreen(),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to open chatbot right now. Please try again.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFloatingChatAssistant() {
    return Positioned(
      right: 16,
      bottom: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 230),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF4A90E2),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.12),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text(
              'Hi, I am bot. How can I assist you?',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'chat_assistant_button',
            backgroundColor: const Color(0xFF4A90E2),
            onPressed: _openChatbot,
            tooltip: 'Chat Assistant',
            child: const Text(
              '🤖',
              style: TextStyle(fontSize: 24),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final locationProvider = Provider.of<LocationProvider>(context);
    final user = authProvider.user;
    final userName = user?['full_name'] ?? 'Guest';

    // Show welcome animation
    if (_showWelcomeAnimation) {
      return _buildWelcomeAnimation();
    }

    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // KSRTC Themed Header
                _buildKSRTCHeader(userName, authProvider),

                // Search Bar
                _buildSearchBar(),
                const SizedBox(height: 8),

                // Map Section
                _buildMapSection(locationProvider),

                // Feature Grid
                Expanded(
                  child: _buildFeatureGrid(),
                ),
              ],
            ),
          ),
          _buildFloatingChatAssistant(),
        ],
      ),
    );
  }

  Widget _buildKSRTCHeader(String userName, AuthProvider authProvider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.gradientStart, AppColors.gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.secondaryColor, width: 3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondaryColor.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.person,
              color: AppColors.primaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, $userName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const Text(
                  '🚌 KSRTC Smart Transport',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserProfileScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            onPressed: () => _showLogoutDialog(authProvider),
          ),
        ],
      ),
    );
  }

  void _showLogoutDialog(AuthProvider authProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              await authProvider.logout(context);
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/register',
                  (route) => false,
                );
              }
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.search, color: Colors.grey),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Locate Route/Destination',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Colors.grey),
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ImprovedJourneyPlannerScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapSection(LocationProvider locationProvider) {
    final hasError = locationProvider.errorMessage != null;
    final lat = locationProvider.currentLatitude;
    final lng = locationProvider.currentLongitude;
    final accuracy = locationProvider.currentPosition?.accuracy;
    final hasCurrentLocation = lat != null && lng != null;

    if (!hasCurrentLocation) {
      return Container(
        height: 220,
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (_isLoadingLocation) const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              _isLoadingLocation
                  ? 'Getting your current location...'
                  : 'Current location not available',
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 8),
            Text(
              'Please click "Allow" in browser prompt and tap Retry',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            if (accuracy != null) ...[
              const SizedBox(height: 6),
              Text(
                'Last accuracy: ±${accuracy.toStringAsFixed(0)}m',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
              ),
            ],
            if (locationProvider.errorMessage != null) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  locationProvider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.orange.shade800),
                ),
              ),
            ],
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _initializeLocation,
              icon: const Icon(Icons.my_location),
              label: const Text('Retry Location'),
            ),
          ],
        ),
      );
    }

    // Keep map centered when better location updates arrive.
    _moveMapToLocation(lat, lng);

    return Container(
      height: 220,
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: LatLng(lat, lng),
                initialZoom: 14,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(lat, lng),
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: CustomPaint(
                          painter: SimpleGPSPinPainter(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _openFullScreenMap(lat, lng),
                  splashColor: AppColors.primaryColor.withOpacity(0.12),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                child: InkWell(
                  onTap: () => _openFullScreenMap(lat, lng),
                  borderRadius: BorderRadius.circular(20),
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.fullscreen,
                      color: AppColors.primaryColor,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            // Location error banner
            if (hasError)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade700.withOpacity(0.95),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_off,
                          color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          locationProvider.errorMessage ?? 'Location unavailable',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await _initializeLocation();
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Enable',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // My Location Button
            Positioned(
              bottom: 16,
              right: 16,
              child: FloatingActionButton(
                mini: true,
                backgroundColor: Colors.white,
                onPressed: () async {
                  if (_locationRequestInFlight) return;
                  _locationRequestInFlight = true;
                  setState(() => _isLoadingLocation = true);
                  try {
                    final locationProvider =
                        Provider.of<LocationProvider>(context, listen: false);
                    final position = await locationProvider
                        .getCurrentLocation(
                          useGPS: true,
                          allowApproximate: true,
                        )
                        .timeout(const Duration(seconds: 14), onTimeout: () => null);

                    if (!mounted) return;

                    if (position != null && _mapController != null) {
                      _mapController!.move(
                        LatLng(position.latitude, position.longitude),
                        14,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            position.accuracy > 3000
                                ? '📍 Approximate location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)} (±${position.accuracy.toStringAsFixed(0)}m)'
                                : '📍 Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    } else {
                      final fallbackLat = locationProvider.currentLatitude;
                      final fallbackLng = locationProvider.currentLongitude;
                      if (fallbackLat != null &&
                          fallbackLng != null &&
                          _mapController != null) {
                        _mapController!.move(LatLng(fallbackLat, fallbackLng), 14);
                        final fallbackAccuracy =
                            locationProvider.currentPosition?.accuracy ?? 0;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '📍 Using best available location (±${fallbackAccuracy.toStringAsFixed(0)}m).',
                            ),
                            duration: const Duration(seconds: 3),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                                '⚠️ Could not get location. Please allow browser location and retry.'),
                            duration: Duration(seconds: 4),
                            backgroundColor: Colors.orange,
                          ),
                        );
                      }
                    }
                  } catch (_) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                              '⚠️ Location request timed out. Please retry after allowing browser location.'),
                          duration: Duration(seconds: 4),
                          backgroundColor: Colors.orange,
                        ),
                      );
                    }
                  } finally {
                    _locationRequestInFlight = false;
                    if (mounted) {
                      setState(() => _isLoadingLocation = false);
                    }
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryColor.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.my_location,
                    color: AppColors.primaryColor,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureGrid() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: 'Journey Planner',
                  icon: Icons.explore,
                  color: AppColors.iconBlue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const ImprovedJourneyPlannerScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  title: 'Track Live Route',
                  icon: Icons.map,
                  color: AppColors.iconGreen,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TrackLiveRouteScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: 'Nearby Stops',
                  icon: Icons.place_rounded,
                  color: AppColors.iconRed,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NearbyStopsScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  title: 'Fare Calculator',
                  icon: Icons.calculate,
                  color: AppColors.iconYellow,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FareCalculatorScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: 'Time Table',
                  icon: Icons.schedule,
                  color: AppColors.iconOrange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const TimeTableScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  title: 'My Passes',
                  icon: Icons.card_membership,
                  color: AppColors.iconPurple,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const PassManagementScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: 'Feedback',
                  icon: Icons.feedback,
                  color: AppColors.iconBlue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const FeedbackScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFeatureCard(
                  title: 'Track A Bus',
                  icon: Icons.directions_bus,
                  color: AppColors.iconGreen,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const EnhancedTrackBusScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildFeatureCard(
                  title: 'Contact Us',
                  icon: Icons.contact_support,
                  color: AppColors.iconRed,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ContactUsScreen(),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: SizedBox()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.white, color.withOpacity(0.05)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: color.withOpacity(0.3),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
                spreadRadius: 1,
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.2), color.withOpacity(0.05)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(
                  icon,
                  size: 36,
                  color: color,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.black87),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
    );
  }

  Widget _buildKSRTCFeatureCard({
    required String title,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeAnimation() {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _welcomeController,
        builder: (context, child) {
          final screenWidth = MediaQuery.of(context).size.width;
          final screenHeight = MediaQuery.of(context).size.height;

          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1a237e),
                  Color(0xFF283593),
                  Color(0xFF3949ab),
                  AppColors.primaryColor,
                ],
              ),
            ),
            child: Stack(
              children: [
                // Animated stars background
                ...List.generate(20, (index) {
                  return Positioned(
                    left: (index * 67.5) % screenWidth,
                    top: (index * 43.2) % (screenHeight * 0.4),
                    child: AnimatedBuilder(
                      animation: _shimmerController,
                      builder: (context, child) {
                        final opacity = (math.sin(
                                    (_shimmerController.value * 2 * math.pi) +
                                        index) +
                                1) /
                            2;
                        return Icon(
                          Icons.star,
                          size: 8 + (index % 3) * 4,
                          color: Colors.white.withOpacity(opacity * 0.6),
                        );
                      },
                    ),
                  );
                }),

                // City silhouette at bottom
                Positioned(
                  bottom: 150,
                  left: 0,
                  right: 0,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(8, (index) {
                        return Container(
                          width: screenWidth / 10,
                          height: 40.0 + (index % 3) * 30,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.3),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),

                // Road with bus stop
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: 150,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.grey[700]!,
                          Colors.grey[800]!,
                          Colors.grey[900]!,
                        ],
                      ),
                    ),
                    child: Stack(
                      children: [
                        // Road texture - horizontal lines
                        ...List.generate(8, (index) {
                          return Positioned(
                            left: 0,
                            right: 0,
                            top: 10.0 + (index * 17),
                            child: Container(
                              height: 1,
                              color: Colors.black.withOpacity(0.15),
                            ),
                          );
                        }),
                        // Road lines (animated moving)
                        ...List.generate(6, (index) {
                          return AnimatedBuilder(
                            animation: _welcomeController,
                            builder: (context, child) {
                              final offset = (_welcomeController.value *
                                      screenWidth *
                                      1.5) %
                                  (screenWidth / 3);
                              return Positioned(
                                left: (index * screenWidth / 3) - offset,
                                top: 70,
                                child: Container(
                                  width: screenWidth / 6,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: Colors.yellow[600],
                                    borderRadius: BorderRadius.circular(2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 3,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                        // Road edge lines
                        Positioned(
                          top: 10,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 3,
                            color: Colors.grey[600],
                          ),
                        ),
                        Positioned(
                          bottom: 10,
                          left: 0,
                          right: 0,
                          child: Container(
                            height: 3,
                            color: Colors.grey[600],
                          ),
                        ),
                        // Bus stop sign
                        Positioned(
                          left: screenWidth * 0.55,
                          bottom: 155,
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: Column(
                              children: [
                                // Sign pole
                                Container(
                                  width: 5,
                                  height: 65,
                                  decoration: BoxDecoration(
                                    color: Colors.grey[700],
                                    borderRadius: BorderRadius.circular(2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 4,
                                        offset: const Offset(2, 2),
                                      ),
                                    ],
                                  ),
                                ),
                                // Sign board
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[800],
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: Colors.white, width: 2.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        blurRadius: 6,
                                        offset: const Offset(2, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.directions_bus,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Sidewalk at bus stop
                        Positioned(
                          left: screenWidth * 0.45,
                          right: screenWidth * 0.35,
                          bottom: 145,
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: Colors.grey[500],
                                borderRadius: BorderRadius.circular(3),
                                border: Border.all(
                                    color: Colors.grey[600]!, width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 3,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Man waiting at bus stop (disappears when picked up)
                AnimatedBuilder(
                  animation: _welcomeController,
                  builder: (context, child) {
                    final progress = _welcomeController.value;
                    final isWaving = progress > 0.5 && progress < 0.7;
                    final hasBoarded = progress >= 0.72;

                    if (hasBoarded) {
                      return const SizedBox.shrink();
                    }

                    return Positioned(
                      left: screenWidth * 0.52,
                      bottom: 153,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: SizedBox(
                          width: 40,
                          height: 70,
                          child: Stack(
                            children: [
                              // Body
                              Positioned(
                                bottom: 20,
                                left: 10,
                                child: Container(
                                  width: 20,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Colors.blue[800],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              // Head
                              Positioned(
                                top: 5,
                                left: 12,
                                child: Container(
                                  width: 16,
                                  height: 16,
                                  decoration: BoxDecoration(
                                    color: Colors.brown[300],
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              // Waving arm
                              if (isWaving)
                                Positioned(
                                  top: 22,
                                  right: 5,
                                  child: AnimatedBuilder(
                                    animation: _pulseController,
                                    builder: (context, child) {
                                      return Transform.rotate(
                                        angle: -0.5 +
                                            (math.sin(_pulseController.value *
                                                    2 *
                                                    math.pi) *
                                                0.3),
                                        child: Container(
                                          width: 3,
                                          height: 18,
                                          color: Colors.brown[300],
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              // Regular arm
                              if (!isWaving)
                                Positioned(
                                  top: 25,
                                  right: 10,
                                  child: Container(
                                    width: 3,
                                    height: 15,
                                    color: Colors.brown[300],
                                  ),
                                ),
                              // Left arm
                              Positioned(
                                top: 25,
                                left: 10,
                                child: Container(
                                  width: 3,
                                  height: 15,
                                  color: Colors.brown[300],
                                ),
                              ),
                              // Legs
                              Positioned(
                                bottom: 0,
                                left: 12,
                                child: Container(
                                  width: 3,
                                  height: 22,
                                  color: Colors.brown[600],
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                left: 18,
                                child: Container(
                                  width: 3,
                                  height: 22,
                                  color: Colors.brown[600],
                                ),
                              ),
                              // Briefcase
                              Positioned(
                                bottom: 20,
                                left: 2,
                                child: Container(
                                  width: 8,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.brown[800],
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),

                // Animated blue bus moving left to right
                AnimatedBuilder(
                  animation: _welcomeController,
                  builder: (context, child) {
                    final progress = _welcomeController.value;
                    double busLeft;

                    // Bus movement LEFT TO RIGHT:
                    // 0.0-0.6: Approach from left
                    // 0.6-0.75: Stop at bus stop
                    // 0.75-1.0: Drive away to right

                    if (progress < 0.6) {
                      // Approaching from far left (-200 pixels offscreen)
                      busLeft = -220 + (screenWidth * 0.6 * (progress / 0.6));
                    } else if (progress < 0.75) {
                      // Stopped at bus stop
                      busLeft = screenWidth * 0.4;
                    } else {
                      // Driving away to the right (exits screen)
                      busLeft = screenWidth * 0.4 +
                          (screenWidth * 0.7 * ((progress - 0.75) / 0.25));
                    }

                    final isStopped = progress >= 0.6 && progress < 0.75;
                    final doorOpen = progress >= 0.65 && progress < 0.74;

                    return Positioned(
                      left: busLeft,
                      bottom: 155,
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            final bounce = isStopped
                                ? 0.0
                                : math.sin(
                                        _pulseController.value * 2 * math.pi) *
                                    2;
                            final wheelRotation = isStopped
                                ? 0.0
                                : _welcomeController.value * 8 * math.pi;

                            return Transform.translate(
                              offset: Offset(0, bounce),
                              child: SizedBox(
                                width: 200,
                                height: 110,
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Bus shadow
                                    Positioned(
                                      bottom: -5,
                                      left: 10,
                                      right: 10,
                                      child: Container(
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.3),
                                          borderRadius:
                                              BorderRadius.circular(30),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  Colors.black.withOpacity(0.3),
                                              blurRadius: 15,
                                              spreadRadius: 5,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Bus body (blue modern coach)
                                    Positioned(
                                      top: 15,
                                      left: 5,
                                      right: 5,
                                      bottom: 25,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: const Color(
                                              0xFF1565C0), // Deep blue like image
                                          borderRadius:
                                              BorderRadius.circular(15),
                                          border: Border.all(
                                              color: const Color(0xFF0D47A1),
                                              width: 2),
                                        ),
                                        child: Stack(
                                          children: [
                                            // Top curved section
                                            Positioned(
                                              top: 0,
                                              left: 0,
                                              right: 0,
                                              height: 12,
                                              child: Container(
                                                decoration: const BoxDecoration(
                                                  color: Color(0xFF1976D2),
                                                  borderRadius:
                                                      BorderRadius.only(
                                                    topLeft:
                                                        Radius.circular(13),
                                                    topRight:
                                                        Radius.circular(13),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            // Windows row
                                            Positioned(
                                              top: 15,
                                              left: 15,
                                              right: 15,
                                              height: 30,
                                              child: Row(
                                                children: List.generate(5, (i) {
                                                  return Expanded(
                                                    child: Container(
                                                      margin: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 3),
                                                      decoration: BoxDecoration(
                                                        color: Colors
                                                            .lightBlue[50],
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(4),
                                                        border: Border.all(
                                                            color: const Color(
                                                                0xFF0D47A1),
                                                            width: 1.5),
                                                      ),
                                                    ),
                                                  );
                                                }),
                                              ),
                                            ),
                                            // Door (opens when stopped)
                                            Positioned(
                                              left: doorOpen ? 25 : 15,
                                              top: 50,
                                              child: AnimatedContainer(
                                                duration: const Duration(
                                                    milliseconds: 300),
                                                width: doorOpen ? 5 : 20,
                                                height: 20,
                                                decoration: BoxDecoration(
                                                  color: doorOpen
                                                      ? Colors.black87
                                                      : const Color(0xFF0D47A1),
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                ),
                                              ),
                                            ),
                                            // White stripe
                                            Positioned(
                                              top: 47,
                                              left: 40,
                                              right: 10,
                                              child: Container(
                                                height: 3,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Front headlights
                                    Positioned(
                                      right: 12,
                                      top: 35,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Colors.yellow[300],
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.yellow
                                                  .withOpacity(0.8),
                                              blurRadius: 6,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      right: 12,
                                      top: 50,
                                      child: Container(
                                        width: 10,
                                        height: 10,
                                        decoration: BoxDecoration(
                                          color: Colors.yellow[300],
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.yellow
                                                  .withOpacity(0.8),
                                              blurRadius: 6,
                                              spreadRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    // Front wheel (rotating)
                                    Positioned(
                                      right: 30,
                                      bottom: 5,
                                      child: Transform.rotate(
                                        angle: wheelRotation,
                                        child: Container(
                                          width: 35,
                                          height: 35,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[900],
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.grey[700]!,
                                                width: 3),
                                          ),
                                          child: Stack(
                                            children: [
                                              Center(
                                                child: Container(
                                                  width: 15,
                                                  height: 15,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[600],
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                              // Wheel spokes
                                              ...List.generate(4, (i) {
                                                return Transform.rotate(
                                                  angle: (i * math.pi / 2),
                                                  child: Center(
                                                    child: Container(
                                                      width: 2,
                                                      height: 25,
                                                      color: Colors.grey[700],
                                                    ),
                                                  ),
                                                );
                                              }),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Rear wheel (rotating)
                                    Positioned(
                                      left: 30,
                                      bottom: 5,
                                      child: Transform.rotate(
                                        angle: wheelRotation,
                                        child: Container(
                                          width: 35,
                                          height: 35,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[900],
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.grey[700]!,
                                                width: 3),
                                          ),
                                          child: Stack(
                                            children: [
                                              Center(
                                                child: Container(
                                                  width: 15,
                                                  height: 15,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey[600],
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                              ),
                                              // Wheel spokes
                                              ...List.generate(4, (i) {
                                                return Transform.rotate(
                                                  angle: (i * math.pi / 2),
                                                  child: Center(
                                                    child: Container(
                                                      width: 2,
                                                      height: 25,
                                                      color: Colors.grey[700],
                                                    ),
                                                  ),
                                                );
                                              }),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // KSRTC branding
                                    const Positioned(
                                      left: 60,
                                      top: 30,
                                      child: Text(
                                        'KSRTC',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1.5,
                                          shadows: [
                                            Shadow(
                                              color: Colors.black45,
                                              offset: Offset(1, 1),
                                              blurRadius: 2,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),

                // Welcome text at top
                Positioned(
                  top: screenHeight * 0.25,
                  left: 0,
                  right: 0,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ScaleTransition(
                      scale: _scaleAnimation,
                      child: Column(
                        children: [
                          AnimatedBuilder(
                            animation: _shimmerController,
                            builder: (context, child) {
                              return ShaderMask(
                                shaderCallback: (bounds) {
                                  return LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: const [
                                      Colors.white70,
                                      Colors.white,
                                      Colors.yellow,
                                      Colors.white,
                                      Colors.white70,
                                    ],
                                    stops: [
                                      _shimmerController.value * 0.5 - 0.2,
                                      _shimmerController.value * 0.5,
                                      _shimmerController.value * 0.5 + 0.1,
                                      _shimmerController.value * 0.5 + 0.2,
                                      _shimmerController.value * 0.5 + 0.4,
                                    ],
                                  ).createShader(bounds);
                                },
                                child: const Text(
                                  'Welcome to KSRTC',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 42,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 2.0,
                                    shadows: [
                                      Shadow(
                                        color: Colors.black26,
                                        offset: Offset(2, 2),
                                        blurRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'Smart Transport System',
                            style: TextStyle(
                              fontSize: 22,
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w400,
                              letterSpacing: 3.0,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 80),
                            height: 3,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.transparent,
                                  Colors.yellow[600]!,
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Particle effects
                ...List.generate(15, (index) {
                  return Positioned(
                    left: (index * 80.0) % screenWidth,
                    top: 100 + (index * 50.0) % (screenHeight * 0.5),
                    child: AnimatedBuilder(
                      animation: _welcomeController,
                      builder: (context, child) {
                        final float = math.sin(
                                (_welcomeController.value * 2 + index) *
                                    math.pi) *
                            20;
                        return Transform.translate(
                          offset: Offset(0, float),
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.4),
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FullScreenMapView extends StatefulWidget {
  final double initialLat;
  final double initialLng;

  const _FullScreenMapView({
    required this.initialLat,
    required this.initialLng,
  });

  @override
  State<_FullScreenMapView> createState() => _FullScreenMapViewState();
}

class _FullScreenMapViewState extends State<_FullScreenMapView> {
  late final MapController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MapController();
  }

  void _centerOnUserLocation(LocationProvider locationProvider) async {
    // Request fresh location
    await locationProvider.getCurrentLocation(
      useGPS: true,
      allowApproximate: true,
    );

    final lat = locationProvider.currentLatitude;
    final lng = locationProvider.currentLongitude;

    if (lat != null && lng != null) {
      _controller.move(LatLng(lat, lng), 15);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);
    final lat = locationProvider.currentLatitude ?? widget.initialLat;
    final lng = locationProvider.currentLongitude ?? widget.initialLng;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map'),
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
            tooltip: 'Exit Full Screen',
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: LatLng(lat, lng),
              initialZoom: 15,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(lat, lng),
                    child: const SizedBox(
                      width: 50,
                      height: 50,
                      child: CustomPaint(
                        painter: SimpleGPSPinPainter(),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          // GPS Button
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              heroTag: 'gps_button_fullscreen',
              onPressed: () => _centerOnUserLocation(locationProvider),
              backgroundColor: Colors.white,
              elevation: 8,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryColor.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.my_location,
                  color: AppColors.primaryColor,
                  size: 26,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class KSRTCBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // Draw decorative elements

    // Clouds - top left
    _drawCloud(canvas, size.width * 0.15, size.height * 0.08);
    _drawCloud(canvas, size.width * 0.5, size.height * 0.05);
    _drawCloud(canvas, size.width * 0.8, size.height * 0.12);

    // KSRTC Logo (top left corner)
    _drawKSRTCLogoSmall(canvas, size.width * 0.08, size.height * 0.08);

    // Buildings/Landmarks silhouettes (top portion)
    _drawBuildingsSilhouettes(canvas, size);

    // Bus illustration (top right)
    _drawBusIllustration(canvas, size.width * 0.85, size.height * 0.1);

    // Landscape layers at bottom
    _drawLandscapeLayers(canvas, size);

    // Scattered city lights/windows
    _drawCityLights(canvas, size);
  }

  void _drawCloud(Canvas canvas, double x, double y) {
    final cloudPaint = Paint()..color = Colors.white.withOpacity(0.2);

    // Draw cloud as overlapping circles
    canvas.drawCircle(Offset(x, y), 15, cloudPaint);
    canvas.drawCircle(Offset(x + 12, y), 18, cloudPaint);
    canvas.drawCircle(Offset(x + 24, y), 15, cloudPaint);
    canvas.drawCircle(Offset(x + 6, y - 10), 12, cloudPaint);
    canvas.drawCircle(Offset(x + 18, y - 10), 12, cloudPaint);
  }

  void _drawKSRTCLogoSmall(Canvas canvas, double x, double y) {
    final paint = Paint()..color = Colors.white.withOpacity(0.15);

    // Circle
    canvas.drawCircle(Offset(x, y), 12, paint);

    // K text representation (just a rectangle for now)
    canvas.drawRect(Rect.fromLTWH(x - 4, y - 3, 8, 6), paint);
  }

  void _drawBuildingsSilhouettes(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withOpacity(0.12);

    // Building 1 (left)
    canvas.drawRect(
        Rect.fromLTWH(size.width * 0.18, size.height * 0.2, 50, 80), paint);
    _drawBuildingRoof(canvas, size.width * 0.18, size.height * 0.2, 50, paint);

    // Building 2 (center-left) - Temple style
    canvas.drawRect(
        Rect.fromLTWH(size.width * 0.33, size.height * 0.15, 55, 85), paint);
    _drawTempleRoof(canvas, size.width * 0.33, size.height * 0.15, 55, paint);

    // Building 3 (center) - Tall government building
    canvas.drawRect(
        Rect.fromLTWH(size.width * 0.48, size.height * 0.22, 48, 78), paint);
    _drawBuildingRoof(canvas, size.width * 0.48, size.height * 0.22, 48, paint);

    // Building 4 (center-right) - Dome building
    canvas.drawRect(
        Rect.fromLTWH(size.width * 0.63, size.height * 0.18, 55, 82), paint);
    _drawDomeRoof(
        canvas, size.width * 0.63 + 27.5, size.height * 0.18, 30, paint);
  }

  void _drawBuildingRoof(
      Canvas canvas, double x, double y, double width, Paint paint) {
    final path = ui.Path()
      ..moveTo(x, y)
      ..lineTo(x + width / 2, y - 15)
      ..lineTo(x + width, y)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawTempleRoof(
      Canvas canvas, double x, double y, double width, Paint paint) {
    // Temple spire
    final path = ui.Path()
      ..moveTo(x + width / 2, y - 20)
      ..lineTo(x + width * 0.3, y)
      ..lineTo(x + width * 0.7, y)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawDomeRoof(
      Canvas canvas, double cx, double cy, double radius, Paint paint) {
    canvas.drawCircle(Offset(cx, cy), radius, paint);
  }

  void _drawBusIllustration(Canvas canvas, double x, double y) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = Colors.white.withOpacity(0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    // Bus body
    canvas.drawRect(Rect.fromLTWH(x, y, 60, 40), strokePaint);

    // Bus front
    canvas.drawRect(Rect.fromLTWH(x + 50, y + 5, 10, 20), paint);

    // Windows
    canvas.drawRect(Rect.fromLTWH(x + 5, y + 5, 40, 12), strokePaint);

    // Wheels
    canvas.drawCircle(Offset(x + 15, y + 42), 6, paint);
    canvas.drawCircle(Offset(x + 45, y + 42), 6, paint);
  }

  void _drawLandscapeLayers(Canvas canvas, Size size) {
    // Dark road/water layer
    final darkPaint = Paint()..color = const Color(0xFF1A1A3E).withOpacity(0.7);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.85, size.width, size.height * 0.15),
        darkPaint);

    // Yellow landscape band
    final yellowPaint = Paint()
      ..color = const Color(0xFFD4AF37).withOpacity(0.5);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.75, size.width, size.height * 0.1),
        yellowPaint);

    // Green landscape band
    final greenPaint = Paint()
      ..color = const Color(0xFF27AE60).withOpacity(0.6);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.68, size.width, size.height * 0.07),
        greenPaint);

    // Light landscape layer
    final lightPaint = Paint()
      ..color = const Color(0xFF95C225).withOpacity(0.5);
    canvas.drawRect(
        Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.06),
        lightPaint);

    // Tree on left
    _drawTree(canvas, size.width * 0.1, size.height * 0.6);
  }

  void _drawTree(Canvas canvas, double x, double y) {
    final treePaint = Paint()..color = Colors.white.withOpacity(0.15);

    // Tree canopy
    canvas.drawCircle(Offset(x, y), 30, treePaint);
    canvas.drawCircle(Offset(x - 15, y + 10), 25, treePaint);

    // Tree trunk
    canvas.drawRect(Rect.fromLTWH(x - 5, y + 25, 10, 35), treePaint);
  }

  void _drawCityLights(Canvas canvas, Size size) {
    final lightPaint = Paint()..color = Colors.white.withOpacity(0.08);

    // Scattered lights on buildings
    final positions = [
      (size.width * 0.22, size.height * 0.3),
      (size.width * 0.26, size.height * 0.35),
      (size.width * 0.37, size.height * 0.28),
      (size.width * 0.42, size.height * 0.33),
      (size.width * 0.52, size.height * 0.32),
      (size.width * 0.58, size.height * 0.36),
      (size.width * 0.67, size.height * 0.3),
      (size.width * 0.72, size.height * 0.34),
      (size.width * 0.78, size.height * 0.28),
    ];

    for (var pos in positions) {
      canvas.drawRect(Rect.fromLTWH(pos.$1, pos.$2, 5, 7), lightPaint);
      canvas.drawRect(Rect.fromLTWH(pos.$1 + 7, pos.$2, 5, 7), lightPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom painter for simple GPS location pin icon
class SimpleGPSPinPainter extends CustomPainter {
  const SimpleGPSPinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const iconColor = Color(0xFF1B171C);
    final center = Offset(size.width / 2, size.height * 0.43);
    final outerRadius = size.width * 0.43;

    final fillPaint = Paint()
      ..color = iconColor
      ..style = PaintingStyle.fill;

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    // Outer dark circle
    canvas.drawCircle(center, outerRadius, fillPaint);

    // Bottom pin tip
    final tipY = size.height - 2;
    final baseY = center.dy + outerRadius * 0.55;
    final baseHalfWidth = outerRadius * 0.34;
    final pointerPath = ui.Path()
      ..moveTo(center.dx - baseHalfWidth, baseY)
      ..lineTo(center.dx + baseHalfWidth, baseY)
      ..lineTo(center.dx, tipY)
      ..close();
    canvas.drawPath(pointerPath, fillPaint);

    // Inner white circle
    final innerRadius = outerRadius * 0.62;
    final innerCenter = Offset(center.dx, center.dy - outerRadius * 0.02);
    canvas.drawCircle(innerCenter, innerRadius, whitePaint);

    // Person head
    final headCenter =
        Offset(innerCenter.dx, innerCenter.dy - innerRadius * 0.35);
    final headRadius = innerRadius * 0.34;
    canvas.drawCircle(headCenter, headRadius, fillPaint);

    // Person shoulders/body
    final bodyTopY = headCenter.dy + headRadius * 0.9;
    final bodyBottomY = innerCenter.dy + innerRadius * 0.68;
    final bodyHalfWidth = innerRadius * 0.82;
    final bodyPath = ui.Path()
      ..moveTo(innerCenter.dx - bodyHalfWidth, bodyBottomY)
      ..quadraticBezierTo(
        innerCenter.dx - innerRadius * 0.48,
        bodyTopY,
        innerCenter.dx,
        bodyTopY,
      )
      ..quadraticBezierTo(
        innerCenter.dx + innerRadius * 0.48,
        bodyTopY,
        innerCenter.dx + bodyHalfWidth,
        bodyBottomY,
      )
      ..quadraticBezierTo(
        innerCenter.dx,
        bodyBottomY + innerRadius * 0.45,
        innerCenter.dx - bodyHalfWidth,
        bodyBottomY,
      )
      ..close();
    canvas.drawPath(bodyPath, fillPaint);
  }

  @override
  bool shouldRepaint(SimpleGPSPinPainter oldDelegate) => false;
}

/// Custom painter for bus tracking icon (location pin with bus inside)
class BusTrackingIconPainter extends CustomPainter {
  final Color color;

  BusTrackingIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Draw location pin marker (teardrop shape)
    final path = ui.Path();
    path.moveTo(centerX, 2); // Top point
    path.cubicTo(
      centerX - 5,
      6,
      centerX - 8,
      12,
      centerX - 8,
      16,
    );
    // Left side of pin
    path.cubicTo(
      centerX - 8,
      20,
      centerX - 4,
      24,
      centerX,
      26,
    );
    // Right side of pin
    path.cubicTo(
      centerX + 4,
      24,
      centerX + 8,
      20,
      centerX + 8,
      16,
    );
    path.cubicTo(
      centerX + 8,
      12,
      centerX + 5,
      6,
      centerX,
      2,
    );
    path.close();

    // Fill pin with color
    final pinPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, pinPaint);

    // Draw white background for bus icon
    final circlePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX, centerY - 1), 5.5, circlePaint);

    // Draw mini bus inside the pin
    final busBodyPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Bus body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(centerX - 4, centerY - 3, 8, 4),
        const Radius.circular(0.5),
      ),
      busBodyPaint,
    );

    // Bus windows
    final windowPaint = Paint()
      ..color = Colors.blue[400]!
      ..style = PaintingStyle.fill;
    canvas.drawRect(
      Rect.fromLTWH(centerX - 3, centerY - 2.5, 2, 1.2),
      windowPaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(centerX, centerY - 2.5, 2, 1.2),
      windowPaint,
    );

    // Bus wheels (small dots)
    final wheelPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(centerX - 2.5, centerY + 1.5), 0.8, wheelPaint);
    canvas.drawCircle(Offset(centerX + 2.5, centerY + 1.5), 0.8, wheelPaint);
  }

  @override
  bool shouldRepaint(BusTrackingIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
