import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import 'user/home_screen.dart';
import 'driver/driver_dashboard.dart';
import 'depot_admin/depot_location_dashboard.dart';
import 'super_admin/super_admin_dashboard.dart';

class RoleBasedNavigator extends StatefulWidget {
  const RoleBasedNavigator({super.key});

  @override
  State<RoleBasedNavigator> createState() => _RoleBasedNavigatorState();
}

class _RoleBasedNavigatorState extends State<RoleBasedNavigator>
    with TickerProviderStateMixin {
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
    });
  }

  @override
  void dispose() {
    _welcomeController.dispose();
    _pulseController.dispose();
    _shimmerController.dispose();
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
  Widget build(BuildContext context) {
    // Show welcome animation
    if (_showWelcomeAnimation) {
      return _buildWelcomeAnimation();
    }

    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        final currentUser = authProvider.currentUser;

        if (currentUser == null) {
          return const HomeScreen();
        }

        final role = currentUser.role;

        switch (role) {
          case 'super_admin':
            return const SuperAdminDashboard();

          case 'depot_admin':
            // Use location-specific dashboard with real depot data from user
            print('🏢 Depot Admin Login Detected:');
            print('   User: ${currentUser.username}');
            print('   Depot ID: ${currentUser.depotId}');
            print('   Depot Name: ${currentUser.depotName}');
            print('   Location: ${currentUser.depotLocation}');

            if (currentUser.depotId == null || currentUser.depotId == 0) {
              print('⚠️ WARNING: Depot admin has no depot_id!');
            }

            return DepotLocationDashboard(
              depotId: currentUser.depotId ?? 0,
              depotName: currentUser.depotName ?? currentUser.username,
              location: currentUser.depotLocation ?? 'Unknown',
            );

          case 'driver':
            return const DriverDashboard();

          default:
            return const HomeScreen();
        }
      },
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
                            'Admin Dashboard',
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
