import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';

// Deleting a child's data. Every method returns null when it worked,
// or a message to show the parent when it did not.
class PrivacyService {

  // Deletes the child's watch history, study sessions and saved screen-time days
  // on the server. The child's profile (name, age) stays.
  static Future<String?> deleteActivity(int childId) async {
    try {
      final token = await ApiService.getToken();
      final response = await http
          .delete(
        Uri.parse('${ApiService.baseUrl}/api/children/$childId/activity'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) return null;

      final data = jsonDecode(response.body);
      return (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Could not delete. Please try again.';
    } catch (e) {
      debugPrint('PRIVACY: delete activity failed: $e');
      return 'Cannot connect to the server. Check your internet and try again.';
    }
  }
}