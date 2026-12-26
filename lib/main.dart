import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'screens/auth_gate.dart';
import 'services/session_client.dart';

void main() {
  http.runWithClient(() => runApp(const MyApp()), () => SessionClient());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KidLearn',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      scaffoldMessengerKey: messengerKey,
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFF7F77DD),
      ),
      // AuthGate checks the saved login first, then opens the right screen
      home: const AuthGate(),
    );
  }
}