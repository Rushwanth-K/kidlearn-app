import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'api_service.dart';
import 'consent_service.dart';

// Study time for the School Videos section. This is kept separate from the
// daily play limit (ScreenTimeService), and it is never locked.
// It is recorded only when the parent has switched study tracking on.
class StudyService {

  // Saves one watch of a school lesson. Fire-and-forget: a failure here must
  // never disturb the child, so errors are only printed in debug mode.
  static Future<void> logSchoolWatch({
    required int schoolVideoId,
    required int seconds,
  }) async {
    if (seconds <= 0) {
      debugPrint('STUDY: nothing to save (0 seconds watched)');
      return;
    }

    // Tracking is off unless the parent turned it on: send nothing at all
    if (!await ConsentService.cachedStudyTracking()) {
      debugPrint('STUDY: tracking is off, nothing sent');
      return;
    }

    try {
      final token = await ApiService.getToken();
      final childId = await ApiService.getChildId();
      debugPrint('STUDY: saving $seconds s for lesson $schoolVideoId, child $childId');

      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/videos/school-history'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'child_id': childId,
          'school_video_id': schoolVideoId,
          'duration_watched': seconds,
        }),
      );
      debugPrint('STUDY: server answered ${response.statusCode} ${response.body}');
    } catch (e) {
      debugPrint('STUDY: save error: $e');
    }
  }

  // Study summary for every child of this parent (used by the parent dashboard)
  static Future<List<dynamic>> getStudySummary(int parentId) async {
    try {
      final token = await ApiService.getToken();
      final response = await http.get(
        Uri.parse('${ApiService.baseUrl}/api/videos/school-history/$parentId'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );
      if (response.statusCode != 200) return [];
      final data = jsonDecode(response.body);
      return data is List ? data : [];
    } catch (e) {
      return [];
    }
  }
}