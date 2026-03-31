import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/auth_provider.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../services/api_service.dart';
import '../user/home_screen.dart';
import '../role_based_navigator.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final String role;

  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _depotController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  List<Map<String, dynamic>> _depotSuggestions = [];
  Timer? _debounce;

  // Animation controllers
  late AnimationController _logoController;
  late AnimationController _formController;
  late AnimationController _buttonController;
  late AnimationController _usernameController_;
  late AnimationController _passwordController_;
  late AnimationController _depotController_;

  @override
  void initState() {
    super.initState();

    // Initialize animation controllers
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _formController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _usernameController_ = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _passwordController_ = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    _depotController_ = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    // Start animations with stagger effect
    _animateSequence();

    if (widget.role == AppConstants.roleDepot) {
      _fetchDepotSuggestions();
    }
  }

  Future<void> _animateSequence() async {
    await Future.delayed(const Duration(milliseconds: 100));
    if (mounted) {
      _logoController.forward();
      await Future.delayed(const Duration(milliseconds: 200));
    }
    if (mounted) {
      _usernameController_.forward();
      await Future.delayed(const Duration(milliseconds: 100));
    }
    if (mounted) {
      _passwordController_.forward();
      await Future.delayed(const Duration(milliseconds: 100));
    }
    if (mounted) {
      if (widget.role == AppConstants.roleDepot) {
        _depotController_.forward();
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
    if (mounted) {
      _buttonController.forward();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _usernameController.dispose();
    _passwordController.dispose();
    _depotController.dispose();
    _logoController.dispose();
    _formController.dispose();
    _buttonController.dispose();
    _usernameController_.dispose();
    _passwordController_.dispose();
    _depotController_.dispose();
    super.dispose();
  }

  Future<void> _fetchDepotSuggestions() async {
    final res = await ApiService.getDepots();
    if (res['success'] == true && mounted) {
      setState(() {
        _depotSuggestions =
            List<Map<String, dynamic>>.from(res['data'] as List);
      });
    }
  }

  String _getRoleTitle() {
    switch (widget.role) {
      case AppConstants.roleUser:
        return 'User Login';
      case AppConstants.roleDepot:
        return 'Depot Admin Login';
      case AppConstants.roleDriver:
        return 'Driver Login';
      case AppConstants.roleSuperAdmin:
        return 'Super Admin Login';
      default:
        return 'Login';
    }
  }

  IconData _getRoleIcon() {
    switch (widget.role) {
      case AppConstants.roleUser:
        return Icons.person;
      case AppConstants.roleDepot:
        return Icons.admin_panel_settings;
      case AppConstants.roleDriver:
        return Icons.airport_shuttle;
      case AppConstants.roleSuperAdmin:
        return Icons.supervised_user_circle;
      default:
        return Icons.login;
    }
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) {
      debugPrint('❌ Form validation failed');
      return;
    }

    if (widget.role == AppConstants.roleDepot &&
        _depotController.text.isEmpty) {
      debugPrint('❌ Depot location is empty');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('❌ Please select a depot location'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 3),
          ),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    debugPrint('🔐 Attempting login with:');
    debugPrint('   Username: ${_usernameController.text}');
    debugPrint('   Role: ${widget.role}');
    if (widget.role == AppConstants.roleDepot) {
      debugPrint('   Depot Location: ${_depotController.text}');
    }

    final success = await authProvider.login(
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      role: widget.role,
      depotLocation: widget.role == AppConstants.roleDepot
          ? _depotController.text.trim()
          : null,
    );

    setState(() => _isLoading = false);

    debugPrint('🔄 Login result: success=$success');

    if (success && mounted) {
      // Set flag for post-login animation
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('show_login_animation', true);

      // Navigate to appropriate dashboard
      Widget destination;
      switch (widget.role) {
        case AppConstants.roleUser:
          destination = const HomeScreen();
          break;
        case AppConstants.roleDepot:
          destination = const RoleBasedNavigator();
          break;
        case AppConstants.roleDriver:
          destination = const RoleBasedNavigator();
          break;
        case AppConstants.roleSuperAdmin:
          destination = const RoleBasedNavigator();
          break;
        default:
          return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => destination),
      );
    } else if (mounted) {
      final errorMsg = _getLoginErrorMessage();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppColors.errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  String _getLoginErrorMessage() {
    if (widget.role == AppConstants.roleDepot &&
        _depotController.text.isEmpty) {
      return '❌ Depot location not selected. Please select a location.';
    }
    return '❌ Login failed: Invalid User ID / username / password.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.screenBackground,
      appBar: AppBar(
        title: Text(_getRoleTitle(),
            style: const TextStyle(
                fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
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
      body: Stack(
        children: [
          // Gradient Background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.gradientStart.withOpacity(0.22),
                  AppColors.gradientEnd.withOpacity(0.18),
                  AppColors.secondaryColor.withOpacity(0.10),
                ],
                stops: const [0.0, 0.5, 1.0],
              ),
            ),
          ),
          // Static friendly scene (city + road + bus + weather)
          Positioned.fill(
            child: CustomPaint(
              painter: StaticLoginScenePainter(
                primaryColor: AppColors.primaryColor,
                secondaryColor: AppColors.secondaryColor,
                accentColor: AppColors.accentColor,
              ),
            ),
          ),
          // Form Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 210),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    // Animated Logo/Icon
                    _buildAnimatedLogo(),
                    const SizedBox(height: 40),
                    // Animated Username Field
                    _buildAnimatedUsernameField(),
                    const SizedBox(height: 16),
                    // Animated Password Field
                    _buildAnimatedPasswordField(),
                    // Animated Depot Location Dropdown
                    if (widget.role == AppConstants.roleDepot)
                      _buildAnimatedDepotField(),
                    const SizedBox(height: 24),
                    // Animated Login Button
                    _buildAnimatedButton(),
                    // Register Option (only for Users)
                    if (widget.role == AppConstants.roleUser) ...[
                      const SizedBox(height: 16),
                      _buildRegisterOption(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedLogo() {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.5, end: 1.0).animate(
        CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
      ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1.0).animate(
          CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
        ),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primaryColor.withOpacity(0.15),
                AppColors.primaryColor.withOpacity(0.05)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            shape: BoxShape.circle,
            border: Border.all(
                color: AppColors.primaryColor.withOpacity(0.3), width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryColor.withOpacity(0.1),
                blurRadius: 12,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(
            _getRoleIcon(),
            size: 80,
            color: AppColors.primaryColor,
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedUsernameField() {
    return SlideTransition(
      position:
          Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero).animate(
        CurvedAnimation(parent: _usernameController_, curve: Curves.easeOut),
      ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1.0).animate(
          CurvedAnimation(parent: _usernameController_, curve: Curves.easeOut),
        ),
        child: TextFormField(
          controller: _usernameController,
          decoration: InputDecoration(
            labelText: 'Username',
            prefixIcon:
                const Icon(Icons.person_outline, color: AppColors.primaryColor),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: AppColors.primaryColor.withOpacity(0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                  color: AppColors.primaryColor.withOpacity(0.3), width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryColor, width: 2),
            ),
            filled: true,
            fillColor: AppColors.screenBackground.withOpacity(0.95),
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'Please enter username';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildAnimatedPasswordField() {
    return SlideTransition(
      position:
          Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero).animate(
        CurvedAnimation(parent: _passwordController_, curve: Curves.easeOut),
      ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1.0).animate(
          CurvedAnimation(parent: _passwordController_, curve: Curves.easeOut),
        ),
        child: TextFormField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primaryColor),
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                color: AppColors.primaryColor,
              ),
              onPressed: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: AppColors.primaryColor.withOpacity(0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                  color: AppColors.primaryColor.withOpacity(0.3), width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryColor, width: 2),
            ),
            filled: true,
            fillColor: AppColors.screenBackground.withOpacity(0.95),
          ),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter password';
            }
            return null;
          },
        ),
      ),
    );
  }

  Widget _buildAnimatedDepotField() {
    return Column(
      children: [
        const SizedBox(height: 16),
        SlideTransition(
          position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
              .animate(
            CurvedAnimation(parent: _depotController_, curve: Curves.easeOut),
          ),
          child: FadeTransition(
            opacity: Tween<double>(begin: 0, end: 1.0).animate(
              CurvedAnimation(parent: _depotController_, curve: Curves.easeOut),
            ),
            child: DropdownButtonFormField<String>(
              value:
                  _depotController.text.isEmpty ? null : _depotController.text,
              decoration: InputDecoration(
                labelText: 'Depot Location (Optional)',
                hintText: 'Select your depot location',
                prefixIcon: const Icon(Icons.location_on_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: AppColors.screenBackground.withOpacity(0.95),
              ),
              items: _depotSuggestions.map((depot) {
                final location = depot['location'] ?? '';
                return DropdownMenuItem<String>(
                  value: location,
                  child: Text(depot['depot_name'] ?? location),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _depotController.text = value ?? '';
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAnimatedButton() {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.8, end: 1.0).animate(
        CurvedAnimation(parent: _buttonController, curve: Curves.elasticOut),
      ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1.0).animate(
          CurvedAnimation(parent: _buttonController, curve: Curves.easeOut),
        ),
        child: SizedBox(
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            child: _isLoading
                ? const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Login',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterOption() {
    return FadeTransition(
      opacity: Tween<double>(begin: 0, end: 1.0).animate(
        CurvedAnimation(parent: _buttonController, curve: Curves.easeOut),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            "Don't have an account? ",
            style: TextStyle(color: AppColors.textLight),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const RegisterScreen(),
                ),
              );
            },
            child: const Text(
              'Register',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Static painter for login scene (no moving bus)
class StaticLoginScenePainter extends CustomPainter {
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;

  StaticLoginScenePainter({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final groundTop = size.height * 0.72;
    final roadTop = size.height * 0.79;

    // Sun
    canvas.drawCircle(
      Offset(size.width * 0.83, size.height * 0.13),
      28,
      Paint()..color = primaryColor.withOpacity(0.9),
    );

    // Clouds
    final cloudPaint = Paint()..color = AppColors.textWhite.withOpacity(0.55);
    canvas.drawCircle(
        Offset(size.width * 0.18, size.height * 0.16), 14, cloudPaint);
    canvas.drawCircle(
        Offset(size.width * 0.22, size.height * 0.14), 18, cloudPaint);
    canvas.drawCircle(
        Offset(size.width * 0.26, size.height * 0.16), 14, cloudPaint);

    // City skyline
    final cityPaint = Paint()..color = secondaryColor.withOpacity(0.25);
    final cityBase = size.height * 0.62;
    final blockW = size.width / 10;
    for (var i = 0; i < 10; i++) {
      final height = 32 + (i % 3) * 22 + (i.isEven ? 14 : 0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
              i * blockW, cityBase - height, blockW - 4, height.toDouble()),
          const Radius.circular(4),
        ),
        cityPaint,
      );
    }

    // Green ground
    canvas.drawRect(
      Rect.fromLTWH(0, groundTop, size.width, size.height - groundTop),
      Paint()..color = secondaryColor.withOpacity(0.45),
    );

    // Road
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, roadTop, size.width, size.height - roadTop),
        const Radius.circular(12),
      ),
      Paint()..color = AppColors.textDark.withOpacity(0.72),
    );

    // Road lane marks
    final lanePaint = Paint()
      ..color = primaryColor.withOpacity(0.92)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final startX = 14 + (i * (size.width / 6));
      canvas.drawLine(
        Offset(startX, roadTop + 24),
        Offset(startX + 26, roadTop + 24),
        lanePaint,
      );
    }

    // Static bus
    final busX = size.width * 0.13;
    final busY = roadTop - 34;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(busX, busY, size.width * 0.42, 34),
        const Radius.circular(8),
      ),
      Paint()..color = primaryColor,
    );

    // Bus windows
    final winPaint = Paint()..color = accentColor.withOpacity(0.85);
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(busX + 10 + (i * 34), busY + 8, 24, 12),
          const Radius.circular(3),
        ),
        winPaint,
      );
    }

    // Wheels
    final wheelPaint = Paint()..color = AppColors.textDark;
    canvas.drawCircle(Offset(busX + 28, busY + 37), 8, wheelPaint);
    canvas.drawCircle(
        Offset(busX + size.width * 0.42 - 28, busY + 37), 8, wheelPaint);

    // Friendly markers on ground
    final treePaint = Paint()..color = secondaryColor;
    canvas.drawCircle(Offset(size.width * 0.72, groundTop - 8), 14, treePaint);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.715, groundTop + 6, 5, 18),
      Paint()..color = AppColors.textDark.withOpacity(0.65),
    );

    canvas.drawCircle(Offset(size.width * 0.90, groundTop - 4), 12, treePaint);
    canvas.drawRect(
      Rect.fromLTWH(size.width * 0.897, groundTop + 8, 4, 16),
      Paint()..color = AppColors.textDark.withOpacity(0.65),
    );
  }

  @override
  bool shouldRepaint(StaticLoginScenePainter oldDelegate) {
    return oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.accentColor != accentColor;
  }
}
