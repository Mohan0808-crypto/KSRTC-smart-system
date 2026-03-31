import 'package:flutter/material.dart';
import '../../utils/app_colors.dart';
import '../../models/feedback_model.dart';
import '../../services/api_service.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  final _busNumberController = TextEditingController();
  final _routeController = TextEditingController();
  final _commentsController = TextEditingController();

  String _selectedCategory = 'Service';
  int _rating = 0;
  bool _isSubmitting = false;

  List<FeedbackModel> _myFeedback = [];

  final List<String> _categories = [
    'Service',
    'Cleanliness',
    'Driver Behavior',
    'Safety',
    'Punctuality',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _loadMyFeedback();
  }

  @override
  void dispose() {
    _busNumberController.dispose();
    _routeController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  Future<void> _loadMyFeedback() async {
    try {
      final response = await ApiService.getMyFeedback();

      if (response['success'] == true) {
        final List<dynamic> feedbackData = response['data'] ?? [];
        setState(() {
          _myFeedback =
              feedbackData.map((json) => FeedbackModel.fromJson(json)).toList();
        });
        print('✅ Loaded ${_myFeedback.length} feedback records');
      } else {
        print('❌ Failed to load feedback: ${response['error']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text('Failed to load feedback: ${response['error']}')),
          );
        }
      }
    } catch (e) {
      print('❌ Error loading feedback: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load feedback: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('💬 Send Feedback',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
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
      body: SingleChildScrollView(
        child: Column(
          children: [
            _buildFeedbackForm(),
            const Divider(height: 32, thickness: 2),
            _buildMyFeedbackSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedbackForm() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Submit Feedback',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category),
              ),
              items: _categories
                  .map((category) =>
                      DropdownMenuItem(value: category, child: Text(category)))
                  .toList(),
              onChanged: (value) => setState(() => _selectedCategory = value!),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _busNumberController,
              decoration: const InputDecoration(
                labelText: 'Bus Number (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.directions_bus),
                hintText: 'KA-01-AB-1234',
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _routeController,
              decoration: const InputDecoration(
                labelText: 'Route (Optional)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.route),
                hintText: 'Bangalore - Hosur',
              ),
            ),
            const SizedBox(height: 16),
            const Text('Rating',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Row(
              children: List.generate(
                  5,
                  (index) => IconButton(
                        onPressed: () => setState(() => _rating = index + 1),
                        icon: Icon(
                            index < _rating ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 32),
                      )),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _commentsController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Comments',
                border: OutlineInputBorder(),
                hintText: 'Share your experience...',
                alignLabelWithHint: true,
              ),
              validator: (value) => (value == null || value.isEmpty)
                  ? 'Please enter your feedback'
                  : null,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitFeedback,
                child: _isSubmitting
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Submit Feedback'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyFeedbackSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('My Feedback History',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              Text('${_myFeedback.length} items',
                  style: TextStyle(color: Colors.grey.shade600)),
            ],
          ),
          const SizedBox(height: 16),
          if (_myFeedback.isEmpty)
            const Center(
                child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text('No feedback submitted yet',
                        style: TextStyle(color: Colors.grey))))
          else
            ..._myFeedback.map((feedback) => _buildFeedbackCard(feedback)),
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(FeedbackModel feedback) {
    final statusColors = {
      'PENDING': Colors.orange,
      'RESOLVED': Colors.green,
      'REJECTED': Colors.red
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: AppColors.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(feedback.category,
                      style: const TextStyle(
                          color: AppColors.primaryColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12)),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: statusColors[feedback.status]?.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12)),
                  child: Text(feedback.status,
                      style: TextStyle(
                          color: statusColors[feedback.status],
                          fontWeight: FontWeight.w600,
                          fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                ...List.generate(
                    5,
                    (index) => Icon(
                        index < feedback.rating
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                        size: 18)),
                const SizedBox(width: 8),
                Text('${feedback.rating}/5',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            Text(feedback.feedbackText, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 8),
            Text(_formatDateTime(feedback.createdAt),
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            if (feedback.adminResponse != null) ...[
              const Divider(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.admin_panel_settings,
                            size: 16, color: Colors.blue),
                        SizedBox(width: 4),
                        Text('Admin Response',
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                                fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              Text(feedback.adminResponse!,
                  style: const TextStyle(fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _submitFeedback() async {
    if (!_formKey.currentState!.validate()) return;
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a rating'),
            backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      print(
          '📤 Submitting feedback - Category: $_selectedCategory, Rating: $_rating');

      final response = await ApiService.submitFeedback(
        category: _selectedCategory,
        rating: _rating.toDouble(),
        busNumber: _busNumberController.text.isEmpty
            ? null
            : _busNumberController.text,
        routeId: _routeController.text.isEmpty ? null : _routeController.text,
        feedbackText: _commentsController.text,
      );

      if (response['success'] == true) {
        print(
            '✅ Feedback submitted successfully! ID: ${response['feedback_id']}');

        // Reload feedback list
        await _loadMyFeedback();

        // Clear form
        setState(() {
          _rating = 0;
          _busNumberController.clear();
          _routeController.clear();
          _commentsController.clear();
          _selectedCategory = 'Service';
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content: Text('✅ Feedback submitted successfully!'),
                backgroundColor: Colors.green,
                duration: Duration(seconds: 3)),
          );
        }
      } else {
        print('❌ Failed to submit feedback: ${response['error']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'Failed to submit: ${response['error'] ?? 'Unknown error'}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error submitting feedback: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSubmitting = false);
    }
  }
}
