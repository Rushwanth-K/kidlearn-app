import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

// A parent's current privacy choices, as the server reports them
class ConsentStatus {
  final bool needsConsent;   // true -> the parent must read and agree to the notice
  final bool studyTracking;  // true -> study time in School Videos is recorded
  final String? noticeVersion;
  final DateTime? updatedAt;

  const ConsentStatus({
    required this.needsConsent,
    required this.studyTracking,
    this.noticeVersion,
    this.updatedAt,
  });

  factory ConsentStatus.fromJson(Map<String, dynamic> json) {
    return ConsentStatus(
      needsConsent: json['needs_consent'] == true,
      studyTracking: json['study_tracking'] == true,
      noticeVersion: json['notice_version']?.toString(),
      updatedAt: DateTime.tryParse((json['updated_at'] ?? '').toString())?.toLocal(),
    );
  }
}

// The answer to a save: either the new status, or an error message to show
class ConsentResult {
  final ConsentStatus? status;
  final String? error;
  const ConsentResult({this.status, this.error});
}

class ConsentService {

  // The version of the privacy notice written in the app. It must match the
  // server's version; when the notice text changes, change both.
  static const String noticeVersion = '1.0';

  static Future<Map<String, String>> _headers() async {
    final token = await ApiService.getToken();
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // The study-tracking choice is remembered on the phone, per parent, so the
  // lesson player does not even send a save while tracking is off.
  static Future<String> _trackingKey() async {
    final parentId = await ApiService.getParentId();
    return 'study_tracking_on_$parentId';
  }

  static Future<void> _cacheTracking(bool on) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(await _trackingKey(), on);
  }

  static Future<bool> cachedStudyTracking() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(await _trackingKey()) ?? false;
  }

  // GET the current choice. Returns null when the server cannot be reached.
  static Future<ConsentStatus?> getStatus() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiService.baseUrl}/api/consent'), headers: await _headers())
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) return null;

      final data = jsonDecode(response.body);
      if (data is! Map<String, dynamic>) return null;

      final status = ConsentStatus.fromJson(data);
      await _cacheTracking(status.studyTracking);
      return status;
    } catch (e) {
      debugPrint('CONSENT: could not load: $e');
      return null;
    }
  }

  // Save the parent's agreement and their study-tracking choice
  static Future<ConsentResult> save({required bool studyTracking}) async {
    try {
      final response = await http
          .post(
        Uri.parse('${ApiService.baseUrl}/api/consent'),
        headers: await _headers(),
        body: jsonEncode({
          'agreed': true,
          'notice_version': noticeVersion,
          'study_tracking': studyTracking,
        }),
      )
          .timeout(const Duration(seconds: 30));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data is Map<String, dynamic>) {
        final status = ConsentStatus.fromJson(data);
        await _cacheTracking(status.studyTracking);
        return ConsentResult(status: status);
      }

      final message = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Could not save. Please try again.';
      return ConsentResult(error: message);
    } catch (e) {
      debugPrint('CONSENT: could not save: $e');
      return const ConsentResult(error: 'Cannot connect to the server. Check your internet and try again.');
    }
  }
}