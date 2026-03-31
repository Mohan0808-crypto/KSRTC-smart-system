import 'package:socket_io_client/socket_io_client.dart' as IO;
import '../utils/constants.dart';

class WebSocketService {
  static IO.Socket? _socket;
  static bool _isConnected = false;

  static IO.Socket get socket {
    if (_socket == null) {
      throw Exception('WebSocket not initialized. Call connect() first.');
    }
    return _socket!;
  }

  static bool get isConnected => _isConnected;

  // Connect to WebSocket server
  static void connect() {
    if (_socket != null && _isConnected) {
      print('WebSocket already connected');
      return;
    }

    _socket = IO.io(
      AppConstants.baseUrl.replaceAll('/api', ''),
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.connect();

    _socket!.onConnect((_) {
      print('✅ WebSocket connected');
      _isConnected = true;
    });

    _socket!.onDisconnect((_) {
      print('❌ WebSocket disconnected');
      _isConnected = false;
    });

    _socket!.onError((error) {
      print('WebSocket error: $error');
    });
  }

  // Disconnect from WebSocket
  static void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
      _isConnected = false;
      print('WebSocket disconnected and disposed');
    }
  }

  // Driver joins their bus room
  static void driverJoinBus(int busId) {
    if (_socket == null) {
      connect();
    }
    socket.emit('driverJoin', busId);
    print('Driver joined bus $busId room');
  }

  // User tracks a specific bus
  static void trackBus(int busId) {
    if (_socket == null) {
      connect();
    }
    socket.emit('trackBus', busId);
    print('Tracking bus $busId');
  }

  // User tracks a route
  static void trackRoute(String routeId) {
    if (_socket == null) {
      connect();
    }
    socket.emit('trackRoute', routeId);
    print('Tracking route $routeId');
  }

  // Driver sends location update
  static void sendLocationUpdate({
    required int busId,
    required double latitude,
    required double longitude,
    String? status,
    int? crowdLevel,
    String? nextStop,
  }) {
    if (_socket == null) {
      connect();
    }

    socket.emit('locationUpdate', {
      'busId': busId,
      'latitude': latitude,
      'longitude': longitude,
      if (status != null) 'status': status,
      if (crowdLevel != null) 'crowdLevel': crowdLevel,
      if (nextStop != null) 'nextStop': nextStop,
    });
  }

  // Stop tracking
  static void stopTracking(dynamic id) {
    if (!_isConnected) {
      return;
    }
    socket.emit('stopTracking', id);
    print('Stopped tracking $id');
  }

  // Listen for bus location updates
  static void onBusLocationUpdate(Function(Map<String, dynamic>) callback) {
    if (_socket == null) {
      connect();
    }
    socket.on('busLocationUpdate', (data) {
      callback(data as Map<String, dynamic>);
    });
  }

  // Remove bus location update listener
  static void removeBusLocationUpdateListener() {
    if (_socket != null) {
      _socket!.off('busLocationUpdate');
    }
  }

  // Remove all listeners
  static void removeAllListeners() {
    if (_socket != null) {
      _socket!.clearListeners();
    }
  }
}
