# Project Documentation

## Quick Reference Card

### 🚀 Quick Start Commands

```powershell
# Install dependencies
flutter pub get

# Run app
flutter run

# Build APK
flutter build apk --release

# Run tests
flutter test

# Clean build
flutter clean
```

### 📁 Important Files

- `lib/main.dart` - App entry point
- `lib/screens/auth/role_selection_screen.dart` - Role selection UI
- `lib/screens/user/home_screen.dart` - Main user interface
- `lib/utils/app_colors.dart` - KSRTC color theme
- `lib/utils/constants.dart` - App constants
- `database/schema.sql` - Database structure
- `database/sample_data.sql` - Sample data

### 🎨 KSRTC Theme Colors

```dart
Primary: #B94174 (Pink/Maroon)
Secondary: #8B1E5B
Accent: #FFA726 (Orange)
Success: #4CAF50
Warning: #FF9800
Error: #E53E52
```

### 🚌 Route IDs Reference

- `BLR-KLG-001` - Bangalore to Kollegal
- `BLR-HSR-001` - Bangalore to Hosur
- `BLR-KDG-001` - Bangalore to Kudlu Gate
- `BLR-KNK-001` - Bangalore to Kanakapura
- `BLR-MMH-001` - Bangalore to MM Hills
- `BLR-BLG-001` - Bangalore to Belgaum
- `BLR-TRP-001` - Bangalore to Tirupati
- `MYS-TUM-001` - Mysore to Tumkuru
- `KLR-BLR-001` - Kolar to Bangalore

### 🔐 User Roles

1. **USER** - Regular passenger
   - Track buses
   - Plan journeys
   - Buy passes
   - Give feedback

2. **DEPOT** - Depot administrator
   - Manage buses
   - Assign drivers
   - Handle schedules
   - View feedback

3. **DRIVER** - Bus driver
   - Start/end trips
   - Share location
   - Update status

4. **SUPER_ADMIN** - System administrator
   - Manage all depots
   - System configuration
   - Analytics

### 📊 Database Tables

```sql
users           - User accounts
depots          - Depot locations
routes          - Bus routes
route_stops     - Stops along routes
drivers         - Driver information
buses           - Bus details & status
schedules       - Time schedules
passes          - User passes
feedback        - User feedback
notifications   - System notifications
```

### 🗺️ Depot Locations

1. Bangalore Central Depot
2. Mysore Main Depot
3. Kolar Depot
4. Hosur Depot
5. Kollegal Depot
6. MM Hills Depot
7. Tumkuru Depot
8. Belgaum Depot
9. Tirupati Depot
10. Kanakapura Depot

### ⏰ Bus Timings

- First bus: 04:00 AM
- Last bus: 22:00 - 23:00 (varies by route)
- Frequency: 5-60 minutes (route dependent)

### 🎯 Features Checklist

#### User Features
- ✅ Role selection
- ✅ Login/Register
- ✅ Home screen with map
- ✅ Track bus by number
- ✅ Time table view
- ✅ Journey planner
- ⏳ Nearby stops
- ⏳ Fare calculator
- ⏳ Pass management
- ⏳ Feedback system
- ⏳ Contact us

#### Depot Features
- ⏳ Dashboard
- ⏳ Manage buses
- ⏳ Manage drivers
- ⏳ Schedule management
- ⏳ Feedback handling

#### Driver Features
- ⏳ Dashboard
- ⏳ Trip management
- ⏳ Location sharing
- ⏳ Route navigation

#### Admin Features
- ⏳ System dashboard
- ⏳ Depot management
- ⏳ Route management
- ⏳ Analytics

### 🐛 Common Issues & Fixes

**Issue**: Maps not showing
```
Fix: Add Google Maps API key in AndroidManifest.xml
```

**Issue**: Location not working
```
Fix: Enable location permissions and GPS on device
```

**Issue**: Build errors
```
Fix: Run flutter clean && flutter pub get
```

**Issue**: MySQL connection failed
```
Fix: Check MySQL service is running and credentials in constants.dart
```

### 📞 Support Resources

- Setup Guide: `SETUP_GUIDE.md`
- README: `README.md`
- Database Schema: `database/schema.sql`
- Sample Data: `database/sample_data.sql`

### 🔧 Development Tools

- Flutter SDK: >=3.0.0
- Dart: >=2.19.0
- MySQL: 8.0+
- VS Code / Android Studio
- Android Emulator / Physical Device

### 📝 Code Standards

- Use Provider for state management
- Follow Material Design guidelines
- Maintain KSRTC color theme
- Add comments for complex logic
- Write meaningful variable names
- Handle errors gracefully

### 🚦 Git Workflow

```powershell
# Create feature branch
git checkout -b feature/feature-name

# Commit changes
git add .
git commit -m "Description of changes"

# Push to remote
git push origin feature/feature-name

# Create pull request
```

### 📱 Testing Guidelines

1. Test on multiple screen sizes
2. Test with/without internet
3. Test location permission scenarios
4. Test with real GPS data
5. Test different user roles
6. Test edge cases

### 🎓 Learning Resources

- Flutter: https://flutter.dev/docs
- Provider: https://pub.dev/packages/provider
- Google Maps: https://pub.dev/packages/google_maps_flutter
- MySQL: https://dev.mysql.com/doc/

---

**Project**: KSRTC Smart Transportation System  
**Version**: 1.0.0  
**Last Updated**: December 26, 2025
