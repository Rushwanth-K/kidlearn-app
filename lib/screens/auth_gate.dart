import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import 'child_profile_screen.dart';

// The first screen the app opens. It briefly shows the KidLearn logo while it
// checks whether the parent is already logged in, then sends them to the right place.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {

  @override
  void initState() {
    super.initState();
    _decideFirstScreen();
  }

  // A JWT is three parts separated by dots. The middle part holds the expiry
  // time ("exp", in seconds). Read it and check it is still in the future.
  bool _isTokenValid(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return false;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final map = jsonDecode(payload) as Map<String, dynamic>;
      final exp = map['exp'];
      if (exp is! int) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      return expiry.isAfter(DateTime.now());
    } catch (e) {
      // If the token cannot be read, play safe and ask for login
      return false;
    }
  }

  void _goTo(Widget screen) {
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
  }

  Future<void> _decideFirstScreen() async {
    final token = await ApiService.getToken();

    // No token, or it has expired -> login screen
    if (token == null || !_isTokenValid(token)) {
      _goTo(const LoginScreen());
      return;
    }

    final parentId = await ApiService.getParentId();
    if (parentId == 0) {
      _goTo(const LoginScreen());
      return;
    }

    // Ask the server whether this parent has a child profile yet.
    // null means the check failed (no internet, or the free server is waking up),
    // so we do NOT send them to create a new profile. We just open Home.
    final children = await ApiService.getChildrenOrNull(parentId)
        .timeout(const Duration(seconds: 6), onTimeout: () => null);

    if (children != null && children.isEmpty) {
      _goTo(ChildProfileScreen(parentId: parentId));
    } else {
      _goTo(const HomeScreen());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3C3489),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: const Color(0xFFE24B4A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.play_circle_rounded,
                color: Colors.white,
                size: 40,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'KidLearn',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}