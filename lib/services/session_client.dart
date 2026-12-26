import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import '../screens/login_screen.dart';
import 'api_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<ScaffoldMessengerState> messengerKey =
GlobalKey<ScaffoldMessengerState>();

// Every http request in the app passes through here
class SessionClient extends http.BaseClient {
  final http.Client _inner = IOClient();
  static bool _redirecting = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    final sent = request.headers['Authorization'];

    if (response.statusCode == 401 &&
        sent != null &&
        request.url.toString().startsWith(ApiService.baseUrl)) {
      await _endSession(sent);
    }
    return response;
  }

  static Future<void> _endSession(String sent) async {
    final token = await ApiService.getToken();
    // Ignore late replies for a login that has already been cleared
    if (_redirecting || token == null || sent != 'Bearer $token') return;
    _redirecting = true;

    await ApiService.logout();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
    );
    messengerKey.currentState?.showSnackBar(
      const SnackBar(
        content: Text('Your session has expired. Please log in again.'),
      ),
    );
    _redirecting = false;
  }

  @override
  void close() => _inner.close();
}