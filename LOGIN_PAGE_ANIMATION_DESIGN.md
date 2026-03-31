# LOGIN PAGE ANIMATION & INTERACTIVE DESIGN GUIDE

## Overview
This document specifies animations and interactive design elements for the KSRTC Smart Transportation System login page across all platforms (Mobile, Web, Driver App, Admin).

---

## 1. LOGIN PAGE LAYOUT WITH ANIMATIONS

### Page Structure
```
┌─────────────────────────────────┐
│                                 │
│     [KSRTC LOGO]                │  ← Fade-in + Scale animation
│     (Animated Entry)             │
│                                 │
├─────────────────────────────────┤
│                                 │
│  Username/Email Input Field     │  ← Slide-up + Focus glow
│  [────────────────────────]      │
│                                 │
│  Password Input Field           │
│  [────────────────────────]      │ ← Slide-up + Focus glow
│                                 │
│  Role Selection Dropdown        │
│  [Select Role         ▼]        │ ← Dropdown animation
│                                 │
├─────────────────────────────────┤
│                                 │
│  [  LOGIN BUTTON  ]             │ ← Hover scale + shadow
│                                 │
│  Forgot Password?               │ ← Underline hover effect
│                                 │
│  Don't have account? Sign Up    │ ← Link hover animation
│                                 │
└─────────────────────────────────┘
```

---

## 2. ANIMATIONS SPECIFICATIONS

### 2.1 Logo Animation (Page Load)

**Animation Name:** LogoEntry  
**Duration:** 800ms  
**Timing:** Ease-out

```
Keyframes:
  0% → Opacity: 0%, Scale: 0.8, Y: -30px
  50% → Scale: 1.05 (overshoot)
  100% → Opacity: 100%, Scale: 1.0, Y: 0px

Repeat:** Once on page load
```

**Flutter Implementation:**
```dart
// Logo Animation
animation: Tween<double>(begin: 0, end: 1).animate(
  CurvedAnimation(parent: _controller, curve: Curves.easeOut)
),
transform: Transform.scale(
  scale: 0.8 + (animation.value * 0.2),
  child: Opacity(
    opacity: animation.value,
    child: Image.asset('assets/ksrtc_logo.png', width: 80)
  ),
)
```

---

### 2.2 Text Fields Animation (Input Focus)

**Animation Name:** FieldFocus  
**Duration:** 400ms  
**Trigger:** On field focus

```
On Focus:
  - Border color: Gray → Primary Color (Blue)
  - Border width: 1px → 2px
  - Shadow: None → Glow shadow (blur 8px, opacity 30%)
  - Label scale: 1.0 → 1.05
  - Slide-up: Y: 0px → Y: -5px

Properties:
  - Border radius: 8px
  - Background: White → Light blue tint (10% opacity)
  - Transition curve: Curves.easeInOut
```

**Flutter Implementation:**
```dart
// Text Field with Animation
TextField(
  onFocus: (hasFocus) {
    _focusController.forward();
  },
  decoration: InputDecoration(
    hintText: 'Enter Username',
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: Colors.blue,
        width: 2,
      ),
      borderRadius: BorderRadius.circular(8),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.red, width: 2),
    ),
    filled: true,
    fillColor: _isFocused ? Color(0x1A0066FF) : Colors.white,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  ),
);
```

---

### 2.3 Icon Animation in Text Fields

**Animation Name:** FieldIconRotate  
**Duration:** 300ms  
**Trigger:** On field focus

```
Username Field Icon (rotating):
  0% → Rotation: 0°
  100% → Rotation: 360°

Password Field Icon (eye open/close):
  0% → Toggle visibility icon (closed eye)
  1 click → Switch to open eye icon (smooth slide transition)

Effect:
  - Scale: 1.0 → 1.1 on hover
  - Color change: Gray → Primary color
```

**Flutter Implementation:**
```dart
// Icon with rotation animation
Transform.rotate(
  angle: _iconAngle * 3.14159,
  child: Icon(Icons.person, color: Colors.blue),
)

// Password visibility toggle
IconButton(
  icon: Icon(
    _obscureText ? Icons.visibility_off : Icons.visibility,
    color: Colors.blue,
  ),
  onPressed: () {
    setState(() {
      _obscureText = !_obscureText;
    });
  },
)
```

---

### 2.4 Button Animation (Login Button)

**Animation Name:** ButtonHoverPress  
**Duration:** 150ms on hover, 100ms on press

```
Hover State:
  - Scale: 1.0 → 1.05
  - Shadow: elevation 2 → elevation 8
  - Background: #0066FF → #0052CC
  - Duration: 150ms

Press State:
  - Scale: 1.05 → 0.98
  - Shadow: elevation 8 → elevation 4
  - Duration: 100ms

Release State:
  - Return to normal (100ms)

Loading State (After Click):
  - Button disabled
  - Text opacity: 1.0 → 0.0 (200ms)
  - Loading spinner appears: Opacity 0.0 → 1.0 (200ms)
  - Spinner rotation: Continuous (infinite)
```

**Flutter Implementation:**
```dart
// Button with animations
ElevatedButton(
  onPressed: _isLoading ? null : _handleLogin,
  style: ElevatedButton.styleFrom(
    padding: EdgeInsets.symmetric(horizontal: 40, vertical: 14),
    backgroundColor: Colors.blue,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    ),
    elevation: 2,
  ).copyWith(
    backgroundColor: MaterialStateProperty.resolveWith((states) {
      if (states.contains(MaterialState.hovered)) {
        return Colors.blue.shade700;
      }
      if (states.contains(MaterialState.pressed)) {
        return Colors.blue.shade900;
      }
      return Colors.blue;
    }),
    elevation: MaterialStateProperty.resolveWith((states) {
      if (states.contains(MaterialState.hovered)) return 8.0;
      if (states.contains(MaterialState.pressed)) return 4.0;
      return 2.0;
    }),
  ),
  child: _isLoading
    ? SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(color: Colors.white)
      )
    : Text('LOGIN'),
)
```

---

### 2.5 Error Message Animation

**Animation Name:** ErrorShake  
**Duration:** 400ms  
**Trigger:** On login failure

```
Shake Effect:
  0% → X: 0px
  10% → X: -10px
  20% → X: 10px
  30% → X: -10px
  40% → X: 10px
  50% → X: -5px
  100% → X: 0px

Color Flash:
  - Background: White → Light red (#FFE5E5)
  - Duration: 200ms

Reset:
  - Return to normal: 200ms
```

**Flutter Implementation:**
```dart
// Shake animation for error
Transform.translate(
  offset: Offset(_shakeOffset, 0),
  child: Container(
    padding: EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.red.shade50,
      border: Border.all(color: Colors.red, width: 1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      'Invalid credentials. Please try again.',
      style: TextStyle(color: Colors.red),
    ),
  ),
)

// Trigger shake animation
void _triggerShakeAnimation() {
  _shakeController.forward().then((_) {
    _shakeController.reset();
  });
}
```

---

### 2.6 Dropdown Animation (Role Selection)

**Animation Name:** DropdownExpand  
**Duration:** 250ms  
**Trigger:** On dropdown tap

```
Collapse → Expand:
  - Max height: 48px → Dynamic height
  - Opacity: 100% → 100%
  - Items scale: 0.95 → 1.0
  - Items slide-down effect
  - Chevron rotation: 0° → 180°

Item Hover:
  - Background: Transparent → Light blue
  - Scale: 1.0 → 1.02
  - Color: Gray → Blue

Item Select:
  - Selection highlight animation
  - Dropdown collapses (250ms)
```

**Flutter Implementation:**
```dart
// Custom Dropdown with animation
DropdownButton<String>(
  value: _selectedRole,
  icon: AnimatedRotation(
    turns: _isDropdownOpen ? 0.5 : 0,
    duration: Duration(milliseconds: 250),
    child: Icon(Icons.expand_more),
  ),
  onChanged: (String? newValue) {
    setState(() {
      _selectedRole = newValue!;
    });
  },
  items: <String>['User', 'Driver', 'Admin', 'Super Admin']
    .map<DropdownMenuItem<String>>((String value) {
    return DropdownMenuItem<String>(
      value: value,
      child: Text(value),
    );
  }).toList(),
)
```

---

### 2.7 Success State Animation

**Animation Name:** SuccessCheck  
**Duration:** 1000ms  
**Trigger:** On successful login

```
Sequence:
  1. Checkmark circle appears: Scale 0.0 → 1.0 (300ms)
     - Circle background: Transparent → Green
     - Checkmark draws: Animate stroke (300ms)
  
  2. Success message slides-up: Y: 30px → 0px (300ms)
     - Opacity: 0% → 100%
  
  3. Hold success state: (400ms)
  
  4. Fade out: Opacity 100% → 0% (200ms)
  
  5. Navigate to next screen: Fade-in transition (300ms)

Colors:
  - Success green: #4CAF50
  - Circle background: rgba(76, 175, 80, 0.2)
```

**Flutter Implementation:**
```dart
// Success animation
if (_loginSuccess) {
  return Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ScaleTransition(
          scale: _successAnimation,
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.green, width: 2),
            ),
            child: Icon(
              Icons.check,
              color: Colors.green,
              size: 48,
            ),
          ),
        ),
        SizedBox(height: 20),
        SlideTransition(
          position: _successMessageOffset,
          child: Text(
            'Login Successful!',
            style: TextStyle(
              color: Colors.green,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
```

---

## 3. INTERACTIVE DESIGN FEATURES

### 3.1 Input Validation Visual Feedback

```
Real-time Validation:

Username Field:
  ✓ Valid (3+ chars) → Green checkmark icon
  ✗ Invalid → Red X icon + error message
  
Email Field:
  ✓ Valid format → Green checkmark
  ✗ Invalid format → Red X + "Invalid email format"
  
Password Field:
  ✓ Strong (8+ chars, mixed case, numbers) → Green
  ✓ Medium → Yellow with suggestion
  ✗ Weak → Red with requirements list
  
  Strength meter bar:
  Weak: Red bar, 1/3 filled
  Medium: Yellow bar, 2/3 filled
  Strong: Green bar, 3/3 filled

Role Selection:
  ✓ Selected → Highlight with blue border
  ✓ Hover → Background highlight
```

---

### 3.2 Focus Ring Animation

```
Keyboard navigation support:

Focus State:
  - 2px solid blue border
  - 4px glow shadow (blue, opacity 30%)
  - Scale slight: 1.0 → 1.02

Visible on:
  - Tab key navigation
  - Initial form focus
  - After error state
```

---

### 3.3 Tooltip & Hint Animations

```
Hover Tooltip:
  - Appear: Opacity 0.0 → 1.0 (200ms)
  - Position: Slide-up 10px → 0px
  - Background: Dark semi-transparent
  - Text: White, small font
  - Z-index: Above other elements
  - Auto-hide: After 3 seconds

Password Hint:
  - Show requirements on focus
  - Animate each requirement:
    ✓ Minimum 8 characters
    ✓ At least one uppercase letter
    ✓ At least one number
    ✓ At least one special character
  - Green checkmark when requirement met
  - Animation duration: 100ms per requirement
```

---

### 3.4 Loading State Animation

```
After Button Click:

1. Button text fades out (200ms)
2. Loading spinner appears (200ms)
   - Spinner type: Rotating circle
   - Colors: Primary blue
   - Size: 20px
   - Rotation speed: 1 second per rotation

3. Optional: Pulsing message
   "Verifying credentials..."
   - Opacity pulse: 1.0 ↔ 0.7
   - Duration: 1000ms continuous

4. On success/failure:
   - Spinner fades out
   - Result message appears
```

---

### 3.5 Link & Text Interactive Effects

```
"Forgot Password?" Link:
  Default:
    - Color: Blue
    - Text decoration: None
  
  Hover:
    - Color: Darker blue
    - Underline animation: Slide-right (200ms)
    - Underline width: 0% → 100%
    - Cursor: Pointer
  
  Click:
    - Color: Darker blue
    - Scale: 0.98

"Sign Up Link" / "Don't have account?":
  Default:
    - Color: Gray
    - Text decoration: None
  
  Hover:
    - Color: Blue
    - Underline appears: Slide-right (200ms)
    - Background highlight: Light blue (5% opacity)
```

---

### 3.6 Background Animation (Optional)

```
Subtle moving background:

Option 1 - Gradient Animation:
  - Gradient colors: Blue → Purple → Blue (cycle)
  - Duration: 8 seconds
  - Opacity: 5% (subtle, not distracting)
  - Position shift: Slow horizontal movement

Option 2 - Particle/Dot Pattern:
  - Small dots floating in background
  - Opacity: 3-5%
  - Movement: Slow, random drift
  - Colors: Varying shades of blue

Option 3 - Bus Icon Watermark:
  - Faded KSRTC bus silhouette
  - Opacity: 2%
  - Position: Bottom right corner
  - Rotation: -20° angle
```

---

## 4. RESPONSIVE ANIMATIONS

### 4.1 Mobile (Flutter Mobile)

```
Differences from Desktop:
  - Animations: Slightly faster (50-100ms shorter)
  - Touch feedback: Ripple effect on button press
  - Input fields: Larger tap targets (48px minimum)
  - Keyboard: Push up layout animation when keyboard appears
  - Landscape: Adjust layout, reduce vertical margins
```

**Implementation:**
```dart
// Mobile-specific animations
if (screenWidth < 600) {
  // Faster animations for mobile
  Duration animationDuration = Duration(milliseconds: 300);
} else {
  // Standard animations for tablet/web
  Duration animationDuration = Duration(milliseconds: 400);
}
```

---

### 4.2 Web (Flutter Web)

```
Enhancements:
  - Mouse hover effects (not available on mobile)
  - Cursor changes: pointer on links, text on inputs
  - Button hover: Shadow elevation increase
  - Smooth transitions: All 200-400ms
  - Keyboard shortcuts: Enter to submit
```

---

### 4.3 Desktop Responsiveness

```
Tablet/Desktop:
  - Larger font sizes
  - More spacing between elements
  - Wider input fields (400-500px)
  - Additional animations for mouse hover
  - Cursor feedback
```

---

## 5. ANIMATION TIMING & CURVES

### Standard Timing Functions

```
Curves Used:

1. Curves.easeIn
   - Used for: Disappearing elements, fade-outs
   - Effect: Slow start, fast end
   - Example: Error shake out

2. Curves.easeOut
   - Used for: Appearing elements, fade-ins
   - Effect: Fast start, slow end
   - Example: Logo entry, success message

3. Curves.easeInOut
   - Used for: Smooth transitions
   - Effect: Slow start and end, fast middle
   - Example: Input field slide-up

4. Curves.elasticOut
   - Used for: Playful bounce effects
   - Effect: Overshoot then settle (bouncy)
   - Example: Button press feedback

5. Curves.linear
   - Used for: Continuous rotations
   - Effect: Constant speed
   - Example: Loading spinner
```

---

## 6. ACCESSIBILITY CONSIDERATIONS

### Animation Preferences

```dart
// Respect system animation preferences
if (MediaQuery.of(context).disableAnimations) {
  // Skip animations or use instant transitions
  return Container(); // No animation version
} else {
  // Full animation version
  return AnimatedWidget();
}
```

### Timing Guidelines

```
Minimum duration: 150ms (user can perceive motion)
Maximum duration: 500ms (doesn't feel sluggish)
Too fast: Feels jarring, confusing
Too slow: User loses attention

Recommended ranges:
  - Input focus: 200-400ms
  - Button hover: 150-250ms
  - Page transition: 300-500ms
  - Error feedback: 300-600ms
```

---

## 7. IMPLEMENTATION CHECKLIST

### Before Deployment

- [ ] Logo animation plays smoothly on load
- [ ] Input field focus animations work on all platforms
- [ ] Button hover/press feedback is responsive
- [ ] Error shake animation triggers on validation failure
- [ ] Loading spinner appears after button click
- [ ] Success animation plays on login success
- [ ] Dropdown animations are smooth
- [ ] Responsive behavior on mobile/tablet/desktop
- [ ] Animations are smooth at 60+ FPS
- [ ] No animation stutter or lag observed
- [ ] Animations don't interfere with form input
- [ ] Accessibility features work (reduced motion respected)
- [ ] Animation timing feels natural (not too fast/slow)
- [ ] Color transitions are smooth
- [ ] All animations are subtle and professional

---

## 8. PERFORMANCE OPTIMIZATION

### Animation Optimization Tips

```dart
// Use specific animation types for performance

// ✓ Good: Lightweight animations
Transform.translate()     // GPU accelerated
Transform.scale()         // GPU accelerated
Opacity()                 // GPU accelerated
Color changes             // Single property

// ✗ Avoid: Heavy animations
Layout changes             // Triggers rebuild
Shadow adjustments        // Can be slow
Border radius changes     // Layout recalculation
Multiple property changes // Stagger them instead

// Best practice: Stagger animations
AnimationController _controller = AnimationController(
  duration: Duration(milliseconds: 1000),
);

// Load animation at 0ms
// Button animation at 200ms
// Message animation at 400ms
```

---

## 9. TESTING & VALIDATION

### Animation Testing Steps

```
1. Load page - verify logo animation plays
2. Click username field - verify focus animation
3. Type invalid credentials - verify input animation
4. Click login - verify loading animation
5. Wait for error - verify error shake animation
6. Hover buttons - verify hover effects
7. Test on mobile - verify responsive animations
8. Test keyboard navigation - verify focus rings
9. Test with animations disabled - verify fallback
10. Performance test - check FPS, CPU usage
```

---

## 10. CODE EXAMPLE: COMPLETE LOGIN ANIMATION

```dart
import 'package:flutter/material.dart';

class AnimatedLoginPage extends StatefulWidget {
  @override
  _AnimatedLoginPageState createState() => _AnimatedLoginPageState();
}

class _AnimatedLoginPageState extends State<AnimatedLoginPage>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _formController;
  late AnimationController _errorController;
  late AnimationController _loadingController;

  late Animation<double> _logoAnimation;
  late Animation<Offset> _formAnimation;
  late Animation<double> _errorAnimation;

  bool _isLoading = false;
  bool _loginError = false;
  String _errorMessage = '';
  bool _passwordVisible = false;
  String _selectedRole = 'User';

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();

    // Logo animation
    _logoController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );

    _logoAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOut),
    );

    // Form slide animation
    _formController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );

    _formAnimation = Tween<Offset>(
      begin: Offset(0, 0.3),
      end: Offset(0, 0),
    ).animate(
      CurvedAnimation(parent: _formController, curve: Curves.easeOut),
    );

    // Error animation
    _errorController = AnimationController(
      duration: Duration(milliseconds: 400),
      vsync: this,
    );

    _errorAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _errorController, curve: Curves.easeIn),
    );

    // Loading animation
    _loadingController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );

    // Start animations
    _logoController.forward();
    Future.delayed(Duration(milliseconds: 300), () {
      _formController.forward();
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _formController.dispose();
    _errorController.dispose();
    _loadingController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() {
    // Validate input
    if (_usernameController.text.isEmpty ||
        _passwordController.text.isEmpty) {
      _showError('Please fill all fields');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    _loadingController.repeat();

    // Simulate API call
    Future.delayed(Duration(seconds: 2), () {
      _loadingController.stop();
      setState(() {
        _isLoading = false;
      });

      // Simulate login result
      if (_usernameController.text == 'demo' &&
          _passwordController.text == 'password') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Successful!')),
        );
      } else {
        _showError('Invalid credentials');
      }
    });
  }

  void _showError(String message) {
    setState(() {
      _loginError = true;
      _errorMessage = message;
    });

    _errorController.forward().then((_) {
      Future.delayed(Duration(milliseconds: 3000), () {
        _errorController.reverse();
        setState(() {
          _loginError = false;
        });
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Container(
          height: MediaQuery.of(context).size.height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.blue.shade50, Colors.blue.shade100],
            ),
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo animation
                  ScaleTransition(
                    scale: _logoAnimation,
                    child: FadeTransition(
                      opacity: _logoAnimation,
                      child: Column(
                        children: [
                          Icon(Icons.directions_bus,
                              size: 64, color: Colors.blue),
                          SizedBox(height: 12),
                          Text(
                            'KSRTC Smart Transport',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 40),

                  // Form animation
                  SlideTransition(
                    position: _formAnimation,
                    child: FadeTransition(
                      opacity: _formAnimation,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: 400),
                        child: Column(
                          children: [
                            // Username field
                            TextField(
                              controller: _usernameController,
                              decoration: InputDecoration(
                                hintText: 'Username',
                                prefixIcon: Icon(Icons.person),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Colors.blue,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            SizedBox(height: 16),

                            // Password field
                            TextField(
                              controller: _passwordController,
                              obscureText: !_passwordVisible,
                              decoration: InputDecoration(
                                hintText: 'Password',
                                prefixIcon: Icon(Icons.lock),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _passwordVisible
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _passwordVisible = !_passwordVisible;
                                    });
                                  },
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Colors.blue,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            SizedBox(height: 16),

                            // Role dropdown
                            DropdownButtonFormField<String>(
                              value: _selectedRole,
                              onChanged: (String? newValue) {
                                setState(() {
                                  _selectedRole = newValue!;
                                });
                              },
                              items: <String>[
                                'User',
                                'Driver',
                                'Admin',
                                'Super Admin'
                              ]
                                  .map<DropdownMenuItem<String>>(
                                    (String value) =>
                                        DropdownMenuItem<String>(
                                          value: value,
                                          child: Text(value),
                                        ),
                                  )
                                  .toList(),
                              decoration: InputDecoration(
                                labelText: 'Role',
                                prefixIcon: Icon(Icons.security),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: Colors.blue,
                                    width: 2,
                                  ),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                            SizedBox(height: 24),

                            // Error message
                            if (_loginError)
                              ScaleTransition(
                                scale: _errorAnimation,
                                child: Container(
                                  width: double.infinity,
                                  padding: EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    border: Border.all(
                                      color: Colors.red,
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    _errorMessage,
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ),
                              ),
                            if (_loginError) SizedBox(height: 16),

                            // Login button
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed:
                                    _isLoading ? null : _handleLogin,
                                style: ElevatedButton.styleFrom(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  backgroundColor: Colors.blue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: _isLoading
                                    ? SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        'LOGIN',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                            SizedBox(height: 16),

                            // Links
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: () {},
                                  child: Text('Forgot Password?'),
                                ),
                                SizedBox(width: 16),
                                TextButton(
                                  onPressed: () {},
                                  child: Text('Sign Up'),
                                ),
                              ],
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
        ),
      ),
    );
  }
}
```

---

## Summary

This comprehensive animation and interactive design guide provides:

✓ Detailed animation specifications for all login elements  
✓ Interactive feedback for user actions  
✓ Responsive behavior across platforms  
✓ Performance optimization tips  
✓ Accessibility considerations  
✓ Complete code example for implementation  

All animations enhance user experience without being distracting, follow Material Design principles, and maintain professional appearance.
