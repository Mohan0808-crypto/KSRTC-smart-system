import 'package:flutter/material.dart';

class AppColors {
  // Primary Theme Colors - Yellow & Green Mix
  static const Color primaryColor = Color(0xFFFDB927); // Bright Yellow
  static const Color secondaryColor = Color(0xFF4CAF50); // Green
  static const Color accentColor = Color(0xFF8BC34A); // Light Green
  
  // Gradient Colors - Yellow to Green
  static const Color gradientStart = Color(0xFFFDB927);
  static const Color gradientEnd = Color(0xFF66BB6A);
  
  // Dark Mode Colors
  static const Color darkYellow = Color(0xFFF9A825);
  static const Color darkGreen = Color(0xFF2E7D32);
  
  // Icon Colors
  static const Color iconYellow = Color(0xFFFDB927);
  static const Color iconGreen = Color(0xFF4CAF50);
  static const Color iconLightGreen = Color(0xFF8BC34A);
  static const Color iconOrange = Color(0xFFFF9800);
  static const Color iconBlue = Color(0xFF4A90E2);
  static const Color iconPurple = Color(0xFF9C27B0);
  static const Color iconRed = Color(0xFFE53E52);
  
  // Status Colors
  static const Color successColor = Color(0xFF4CAF50);
  static const Color warningColor = Color(0xFFFDB927);
  static const Color errorColor = Color(0xFFE53E52);
  static const Color infoColor = Color(0xFF2196F3);
  
  // Text Colors
  static const Color textDark = Color(0xFF212121);
  static const Color textLight = Color(0xFF757575);
  static const Color textWhite = Color(0xFFFFFFFF);
  
  // Background Colors
  static const Color cardBackground = Color(0xFFFFFFFF);
  static const Color screenBackground = Color(0xFFF5F5F5);
  
  // Map Colors
  static const Color busMarkerColor = primaryColor;
  static const Color expressBusColor = Color(0xFFE53935); // Red 600
  static const Color normalBusColor = Color(0xFF4ECDC4);
  
  // Linear Gradient
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
