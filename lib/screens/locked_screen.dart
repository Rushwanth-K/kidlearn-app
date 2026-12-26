import 'package:flutter/material.dart';
import '../screen_time_service.dart';
import 'parent_pin_screens.dart';

class LockedScreen extends StatelessWidget {
  const LockedScreen({super.key});

  Future<void> _unlock(BuildContext context) async {
    if (!await requireParentPin(context)) return;
    await ScreenTimeService.resetToday();
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Back goes to Home, never back to the video underneath
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) Navigator.of(context).popUntil((route) => route.isFirst);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF3C3489),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock, color: Colors.white, size: 64),
                  const SizedBox(height: 24),
                  const Text(
                    'Screen Time Limit Reached!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'You have watched enough videos for today.\nCome back tomorrow! 🌟',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFFD9D6F5), height: 1.5),
                  ),
                  const SizedBox(height: 40),
                  ElevatedButton.icon(
                    onPressed: () => _unlock(context),
                    icon: const Icon(Icons.shield),
                    label: const Text('Parent Unlock'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}