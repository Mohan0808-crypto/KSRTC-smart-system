import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapIconHelper {
  /// Creates a front-view red circular bus icon similar to standard transit markers.
  static Future<BitmapDescriptor> createRealtimeBusFrontIcon({
    double size = 120,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    final center = Offset(size / 2, size / 2);
    final radius = size / 2;

    paint.color = const Color(0xFFD83B01);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, paint);

    final busRect =
        Rect.fromLTWH(size * 0.22, size * 0.20, size * 0.56, size * 0.56);
    paint.color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(busRect, Radius.circular(size * 0.08)),
      paint,
    );

    paint.color = const Color(0xFFD83B01);
    final windowRect =
        Rect.fromLTWH(size * 0.28, size * 0.34, size * 0.44, size * 0.20);
    canvas.drawRRect(
      RRect.fromRectAndRadius(windowRect, Radius.circular(size * 0.03)),
      paint,
    );

    final topLine =
        Rect.fromLTWH(size * 0.36, size * 0.28, size * 0.28, size * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(topLine, Radius.circular(size * 0.02)),
      paint,
    );

    canvas.drawCircle(Offset(size * 0.32, size * 0.63), size * 0.04, paint);
    canvas.drawCircle(Offset(size * 0.68, size * 0.63), size * 0.04, paint);

    paint.color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.28, size * 0.73, size * 0.08, size * 0.12),
        Radius.circular(size * 0.04),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.64, size * 0.73, size * 0.08, size * 0.12),
        Radius.circular(size * 0.04),
      ),
      paint,
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  static Future<Uint8List> createRealtimeBusFrontBytes({
    double size = 120,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    final center = Offset(size / 2, size / 2);
    final radius = size / 2;

    paint.color = const Color(0xFFD83B01);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, paint);

    final busRect =
        Rect.fromLTWH(size * 0.22, size * 0.20, size * 0.56, size * 0.56);
    paint.color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(busRect, Radius.circular(size * 0.08)),
      paint,
    );

    paint.color = const Color(0xFFD83B01);
    final windowRect =
        Rect.fromLTWH(size * 0.28, size * 0.34, size * 0.44, size * 0.20);
    canvas.drawRRect(
      RRect.fromRectAndRadius(windowRect, Radius.circular(size * 0.03)),
      paint,
    );

    final topLine =
        Rect.fromLTWH(size * 0.36, size * 0.28, size * 0.28, size * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(topLine, Radius.circular(size * 0.02)),
      paint,
    );

    canvas.drawCircle(Offset(size * 0.32, size * 0.63), size * 0.04, paint);
    canvas.drawCircle(Offset(size * 0.68, size * 0.63), size * 0.04, paint);

    paint.color = Colors.white;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.28, size * 0.73, size * 0.08, size * 0.12),
        Radius.circular(size * 0.04),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.64, size * 0.73, size * 0.08, size * 0.12),
        Radius.circular(size * 0.04),
      ),
      paint,
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  /// Creates a blue user location pin icon similar to navigation apps.
  static Future<BitmapDescriptor> createUserPinIcon({
    double size = 120,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    final cx = size / 2;
    final topR = size * 0.30;
    final topCenter = Offset(cx, size * 0.34);

    paint.color = const Color(0xFF005A9C);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(topCenter, topR, paint);

    final tailPath = Path()
      ..moveTo(size * 0.24, size * 0.46)
      ..quadraticBezierTo(cx, size * 0.98, size * 0.76, size * 0.46)
      ..close();
    canvas.drawPath(tailPath, paint);

    paint.color = Colors.white;
    canvas.drawCircle(topCenter, size * 0.18, paint);

    paint.color = const Color(0xFF005A9C);
    canvas.drawCircle(Offset(cx, size * 0.30), size * 0.05, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.41, size * 0.36, size * 0.18, size * 0.11),
        Radius.circular(size * 0.06),
      ),
      paint,
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  static Future<Uint8List> createUserPinBytes({
    double size = 120,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    final cx = size / 2;
    final topR = size * 0.30;
    final topCenter = Offset(cx, size * 0.34);

    paint.color = const Color(0xFF005A9C);
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(topCenter, topR, paint);

    final tailPath = Path()
      ..moveTo(size * 0.24, size * 0.46)
      ..quadraticBezierTo(cx, size * 0.98, size * 0.76, size * 0.46)
      ..close();
    canvas.drawPath(tailPath, paint);

    paint.color = Colors.white;
    canvas.drawCircle(topCenter, size * 0.18, paint);

    paint.color = const Color(0xFF005A9C);
    canvas.drawCircle(Offset(cx, size * 0.30), size * 0.05, paint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size * 0.41, size * 0.36, size * 0.18, size * 0.11),
        Radius.circular(size * 0.06),
      ),
      paint,
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  /// Creates a custom red bus marker icon with emoji
  static Future<BitmapDescriptor> createRedBusIcon({
    String statusEmoji = '🚍',
    double size = 120,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();

    // Draw red circle background
    paint.color = Colors.red;
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2, paint);

    // Draw white border
    paint.color = Colors.white;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 4;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - 2, paint);

    // Draw bus emoji in center
    final textPainter = TextPainter(
      text: TextSpan(
        text: statusEmoji,
        style: TextStyle(
          fontSize: size * 0.5,
          fontFamily: 'Noto Color Emoji',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final buffer = byteData!.buffer.asUint8List();

    return BitmapDescriptor.fromBytes(buffer);
  }

  /// Creates a KSRTC themed red bus icon (side view) as a marker
  /// Drawn via canvas so it works on all platforms without external assets.
  static Future<BitmapDescriptor> createKsrtcBusIcon({
    double width = 128,
    double height = 84,
    String? statusEmoji,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    // Background transparent
    // Draw bus body (rounded rectangle)
    final bodyRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, height * 0.18, width - 16, height * 0.52),
      const Radius.circular(12),
    );
    paint.color = const Color(0xFFD32F2F); // KSRTC red
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(bodyRRect, paint);

    // Roof strip
    paint.color = const Color(0xFFB71C1C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8, height * 0.12, width - 16, height * 0.08),
        const Radius.circular(8),
      ),
      paint,
    );

    // Windows
    final windowTop = height * 0.24;
    final windowHeight = height * 0.18;
    const windowGap = 6.0;
    const windowCount = 4;
    final windowWidth =
        (width - 16 - (windowGap * (windowCount + 1))) / windowCount;
    paint.color = const Color(0xFFE3F2FD);
    for (var i = 0; i < windowCount; i++) {
      final left = 8 + windowGap + i * (windowWidth + windowGap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, windowTop, windowWidth, windowHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, paint);
    }

    // Door
    final doorWidth = windowWidth * 0.9;
    final doorLeft = width - 8 - windowGap - doorWidth;
    paint.color = const Color(0xFFEDE7F6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
            doorLeft, windowTop, doorWidth, windowHeight + height * 0.14),
        const Radius.circular(6),
      ),
      paint,
    );

    // Wheels
    paint.color = const Color(0xFF212121);
    final wheelRadius = height * 0.15;
    final wheelY = height * 0.76;
    canvas.drawCircle(Offset(8 + wheelRadius + 6, wheelY), wheelRadius, paint);
    canvas.drawCircle(
        Offset(width - (8 + wheelRadius + 6), wheelY), wheelRadius, paint);
    paint.color = const Color(0xFFB0BEC5);
    canvas.drawCircle(
        Offset(8 + wheelRadius + 6, wheelY), wheelRadius * 0.45, paint);
    canvas.drawCircle(Offset(width - (8 + wheelRadius + 6), wheelY),
        wheelRadius * 0.45, paint);

    // Headlight
    paint.color = const Color(0xFFFFF176);
    final headlight = Offset(width - 16, height * 0.56);
    canvas.drawCircle(headlight, 6, paint);

    // KSRTC label
    final tp = TextPainter(
      text: const TextSpan(
        text: 'KSRTC',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 16,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(
      canvas,
      Offset((width - tp.width) / 2, height * 0.44 - tp.height / 2),
    );

    // Optional status emoji bubble at top-left
    if (statusEmoji != null && statusEmoji.isNotEmpty) {
      const badgeSize = 28.0;
      paint.color = Colors.white;
      canvas.drawCircle(const Offset(14, 14), badgeSize / 2, paint);
      final ep = TextPainter(
        text: TextSpan(text: statusEmoji, style: const TextStyle(fontSize: 18)),
        textDirection: TextDirection.ltr,
      );
      ep.layout();
      ep.paint(canvas, Offset(14 - ep.width / 2, 14 - ep.height / 2));
      paint.color = const Color(0xFFEEEEEE);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = 1.5;
      canvas.drawCircle(const Offset(14, 14), badgeSize / 2, paint);
      paint.style = PaintingStyle.fill;
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.fromBytes(data!.buffer.asUint8List());
  }

  // Bytes-only variants for Flutter Map (desktop/web)
  static Future<Uint8List> createKsrtcBusBytes({
    double width = 128,
    double height = 84,
    String? statusEmoji,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint()..isAntiAlias = true;

    final bodyRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(8, height * 0.18, width - 16, height * 0.52),
      const Radius.circular(12),
    );
    paint.color = const Color(0xFFD32F2F);
    paint.style = PaintingStyle.fill;
    canvas.drawRRect(bodyRRect, paint);

    paint.color = const Color(0xFFB71C1C);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8, height * 0.12, width - 16, height * 0.08),
        const Radius.circular(8),
      ),
      paint,
    );

    final windowTop = height * 0.24;
    final windowHeight = height * 0.18;
    const windowGap = 6.0;
    const windowCount = 4;
    final windowWidth =
        (width - 16 - (windowGap * (windowCount + 1))) / windowCount;
    paint.color = const Color(0xFFE3F2FD);
    for (var i = 0; i < windowCount; i++) {
      final left = 8 + windowGap + i * (windowWidth + windowGap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(left, windowTop, windowWidth, windowHeight),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, paint);
    }

    final doorWidth = windowWidth * 0.9;
    final doorLeft = width - 8 - windowGap - doorWidth;
    paint.color = const Color(0xFFEDE7F6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
            doorLeft, windowTop, doorWidth, windowHeight + height * 0.14),
        const Radius.circular(6),
      ),
      paint,
    );

    paint.color = const Color(0xFF212121);
    final wheelRadius = height * 0.15;
    final wheelY = height * 0.76;
    canvas.drawCircle(Offset(8 + wheelRadius + 6, wheelY), wheelRadius, paint);
    canvas.drawCircle(
        Offset(width - (8 + wheelRadius + 6), wheelY), wheelRadius, paint);
    paint.color = const Color(0xFFB0BEC5);
    canvas.drawCircle(
        Offset(8 + wheelRadius + 6, wheelY), wheelRadius * 0.45, paint);
    canvas.drawCircle(Offset(width - (8 + wheelRadius + 6), wheelY),
        wheelRadius * 0.45, paint);

    paint.color = const Color(0xFFFFF176);
    final headlight = Offset(width - 16, height * 0.56);
    canvas.drawCircle(headlight, 6, paint);

    final tp = TextPainter(
      text: const TextSpan(
        text: 'KSRTC',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w900,
          fontSize: 16,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(
        canvas, Offset((width - tp.width) / 2, height * 0.44 - tp.height / 2));

    if (statusEmoji != null && statusEmoji.isNotEmpty) {
      const badgeSize = 28.0;
      paint.color = Colors.white;
      canvas.drawCircle(const Offset(14, 14), badgeSize / 2, paint);
      final ep = TextPainter(
        text: TextSpan(text: statusEmoji, style: const TextStyle(fontSize: 18)),
        textDirection: TextDirection.ltr,
      );
      ep.layout();
      ep.paint(canvas, Offset(14 - ep.width / 2, 14 - ep.height / 2));
      paint.color = const Color(0xFFEEEEEE);
      paint.style = PaintingStyle.stroke;
      paint.strokeWidth = 1.5;
      canvas.drawCircle(const Offset(14, 14), badgeSize / 2, paint);
      paint.style = PaintingStyle.fill;
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  static Future<Uint8List> createDepotBytes({
    double size = 100,
    String emoji = '🏠',
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();

    paint.color = Colors.orange;
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2, paint);

    paint.color = Colors.white;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - 1.5, paint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(
          fontSize: size * 0.5,
          fontFamily: 'Noto Color Emoji',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Creates a custom orange depot/stop marker icon
  static Future<BitmapDescriptor> createDepotIcon({
    String emoji = '🏠',
    double size = 100,
  }) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final paint = Paint();

    // Draw orange circle background
    paint.color = Colors.orange;
    paint.style = PaintingStyle.fill;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2, paint);

    // Draw white border
    paint.color = Colors.white;
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 3;
    canvas.drawCircle(Offset(size / 2, size / 2), size / 2 - 1.5, paint);

    // Draw emoji in center
    final textPainter = TextPainter(
      text: TextSpan(
        text: emoji,
        style: TextStyle(
          fontSize: size * 0.5,
          fontFamily: 'Noto Color Emoji',
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size - textPainter.width) / 2,
        (size - textPainter.height) / 2,
      ),
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final buffer = byteData!.buffer.asUint8List();

    return BitmapDescriptor.fromBytes(buffer);
  }

  /// Gets the appropriate status emoji for a bus
  static String getStatusEmoji(String? status) {
    if (status == null) return '🚍';
    switch (status.toUpperCase()) {
      case 'FAST':
        return '⚡'; // Fast speed
      case 'TRAFFIC':
        return '🚦'; // In traffic
      case 'DELAYED':
        return '⏰'; // Delayed
      case 'ON_TIME':
        return '✅'; // On time
      default:
        return '🚍'; // Default bus
    }
  }
}
