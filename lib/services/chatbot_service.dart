import '../../services/api_service.dart';
import 'dart:async';

class ChatbotService {
  static const String botName = '🚌 KSRTC Helper';

  /// Send message to backend chatbot API
  static Future<Map<String, dynamic>> sendMessage(String message) async {
    try {
      if (message.isEmpty) {
        return {
          'success': false,
          'message': 'Please enter a message',
        };
      }

      // Call backend chatbot API
      final response = await ApiService.post(
        '/chatbot/message',
        {'message': message},
        requiresAuth: true,
      );

      print('🤖 Chatbot API Response: $response');

      if (response['success'] != true) {
        print('❌ Chatbot API failed: ${response['error']}');
        return {
          'success': false,
          'message': response['error'] ?? 'Unable to process your message',
        };
      }

      final data = response['data'] as Map<String, dynamic>? ?? {};
      print('✅ Chatbot API success. Message: ${data['message']}');

      return {
        'success': true,
        'message': data['message'] ?? 'Unable to generate response',
        'intent': data['intent'],
        'buses': data['buses'] ?? [],
        'routes': data['routes'] ?? [],
        'bus': data['bus'],
        'complaintId': data['complaintId'],
      };
    } catch (e) {
      print('❌ Chatbot sendMessage error: $e');
      return {
        'success': false,
        'message': 'Error: ${e.toString()}',
      };
    }
  }

  /// Get next bus information for a given stop
  static Future<Map<String, dynamic>> getNextBusInfo(String stopName) async {
    try {
      return await sendMessage('When is the next bus to $stopName?');
    } catch (e) {
      return {
        'success': false,
        'message': 'Unable to fetch bus information',
      };
    }
  }

  /// Generate bot response based on user query (local fallback)
  static Future<String> generateResponse(String userMessage) async {
    final apiResponse = await sendMessage(userMessage.trim());
    if (apiResponse['success'] == true) {
      return apiResponse['message'] ?? 'Unable to generate response';
    }

    final backendMessage = (apiResponse['message'] ?? '').toString();
    final lower = backendMessage.toLowerCase();

    if (lower.contains('unauthorized') ||
        lower.contains('forbidden') ||
        lower.contains('token') ||
        lower.contains('401')) {
      return '🔐 Your session expired. Please login again, then ask your question.';
    }

    return '⚠️ Chat service is temporarily unavailable. Please try again in a moment.\n\nDetails: $backendMessage';
  }

  /// Get chat history
  static Future<List<Map<String, dynamic>>> getChatHistory() async {
    try {
      final response = await ApiService.get(
        '/chatbot/history',
        requiresAuth: true,
      );

      if (response['success'] != true) {
        return [];
      }

      final history = response['history'] as List<dynamic>? ?? [];
      return history
          .map((item) => {
                'message': item['user_message'] ?? '',
                'response': item['bot_response'] ?? '',
                'timestamp': item['created_at'] ?? '',
              })
          .toList();
    } catch (e) {
      print('Error fetching chat history: $e');
      return [];
    }
  }

  /// Get helpful suggestions for common queries
  static List<String> getSuggestions() {
    return [
      '🚌 When is the next bus to Mysore?',
      '💵 How much is the fare to Bangalore?',
      '📍 Track bus KA-01-AB-2024',
      '🎫 Book a ticket from Bangalore to Mysore',
      '📝 I want to report a complaint',
      '❓ Help me plan my journey',
      '⏰ Show buses in next 30 minutes',
      '🚍 What are the available routes?',
    ];
  }

  /// Calculate fare for a route
  static Future<Map<String, dynamic>> calculateFare(
      String origin, String destination) async {
    try {
      return await sendMessage(
          'How much is the fare from $origin to $destination?');
    } catch (e) {
      return {
        'success': false,
        'message': 'Unable to calculate fare',
      };
    }
  }

  /// Get bus tracking information
  static Future<Map<String, dynamic>> trackBus(String busNumber) async {
    try {
      return await sendMessage('Track bus $busNumber');
    } catch (e) {
      return {
        'success': false,
        'message': 'Unable to track bus',
      };
    }
  }

  /// Register a complaint
  static Future<Map<String, dynamic>> registerComplaint(
      String complaint) async {
    try {
      return await sendMessage(complaint);
    } catch (e) {
      return {
        'success': false,
        'message': 'Unable to register complaint',
      };
    }
  }

  /// Get emoji for message type
  static String getIntentEmoji(String intent) {
    switch (intent) {
      case 'NEXT_BUS':
        return '🚌';
      case 'FARE_INQUIRY':
        return '💵';
      case 'BOOKING':
        return '🎫';
      case 'TRACKING':
        return '📍';
      case 'COMPLAINT':
        return '📝';
      default:
        return '❓';
    }
  }

  /// Quick response templates for common queries
  static String getQuickResponse(String intent) {
    switch (intent) {
      case 'NEXT_BUS':
        return 'Searching for available buses...';
      case 'FARE_INQUIRY':
        return 'Calculating fare...';
      case 'BOOKING':
        return 'Let me help you book a ticket...';
      case 'TRACKING':
        return 'Fetching bus location...';
      case 'COMPLAINT':
        return 'I\'m sorry to hear that. Let me register your complaint...';
      default:
        return 'How can I help you today?';
    }
  }

  /// Get emoji based on crowd level
  static String _getCrowdEmoji(int? level) {
    final crowdLevel = level ?? 0;
    if (crowdLevel <= 20) return '🟢';
    if (crowdLevel <= 50) return '🟡';
    if (crowdLevel <= 80) return '🟠';
    return '🔴';
  }
}
