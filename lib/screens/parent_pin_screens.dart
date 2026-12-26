import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

// The parent's PIN is kept in the phone's secure storage
class ParentPin {
  static const _storage = FlutterSecureStorage();

  // one PIN per parent account on this phone
  static Future<String> _key() async =>
      'parent_pin_${await ApiService.getParentId()}';

  static Future<bool> exists() async =>
      await _storage.read(key: await _key()) != null;

  static Future<void> save(String pin) async {
    await _storage.write(key: await _key(), value: pin);
    await _storage.delete(key: 'pin_fails');
    await _storage.delete(key: 'pin_wait_until');
  }

  // Returns null if correct, otherwise the message to show
  static Future<String?> check(String pin) async {
    final until =
        int.tryParse(await _storage.read(key: 'pin_wait_until') ?? '') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < until) {
      return 'Too many tries. Wait ${((until - now) / 1000).ceil()} seconds.';
    }
    if (pin == await _storage.read(key: await _key())) {
      await _storage.delete(key: 'pin_fails');
      return null;
    }
    final fails =
        (int.tryParse(await _storage.read(key: 'pin_fails') ?? '') ?? 0) + 1;
    if (fails >= 5) {
      await _storage.write(key: 'pin_wait_until', value: '${now + 30000}');
      await _storage.delete(key: 'pin_fails');
      return 'Too many tries. Wait 30 seconds.';
    }
    await _storage.write(key: 'pin_fails', value: '$fails');
    return 'Wrong PIN. Try again.';
  }
}

// true = the parent entered (or just created) the PIN
Future<bool> requireParentPin(BuildContext context) async {
  final exists = await ParentPin.exists();
  if (!context.mounted) return false;
  final ok = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (context) => ParentPinScreen(create: !exists)),
  );
  return ok == true;
}

enum _Mode { enter, create, forgot }

class ParentPinScreen extends StatefulWidget {
  final bool create;
  const ParentPinScreen({super.key, required this.create});

  @override
  State<ParentPinScreen> createState() => _ParentPinScreenState();
}

class _ParentPinScreenState extends State<ParentPinScreen> {
  late _Mode mode = widget.create ? _Mode.create : _Mode.enter;
  final first = TextEditingController();
  final second = TextEditingController();
  String error = '';
  bool busy = false;

  @override
  void dispose() {
    first.dispose();
    second.dispose();
    super.dispose();
  }

  void _switchTo(_Mode next) {
    first.clear();
    second.clear();
    setState(() {
      mode = next;
      error = '';
    });
  }

  // Checks the account password without changing who is logged in
  Future<bool> _passwordOk(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiService.baseUrl}/api/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      final data = jsonDecode(response.body);
      return data['token'] != null &&
          data['parent']['id'] == await ApiService.getParentId();
    } catch (e) {
      return false;
    }
  }

  Future<void> _submit() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    String? message;

    if (mode == _Mode.enter) {
      message = await ParentPin.check(first.text);
      if (message == null) {
        if (mounted) Navigator.pop(context, true);
        return;
      }
      first.clear();
    } else if (mode == _Mode.create) {
      if (first.text.length != 4) {
        message = 'Enter 4 digits';
      } else if (first.text != second.text) {
        message = 'The two PINs do not match';
      } else {
        await ParentPin.save(first.text);
        if (mounted) Navigator.pop(context, true);
        return;
      }
    } else {
      final ok = await _passwordOk(first.text.trim(), second.text.trim());
      if (!mounted) return;
      if (ok) {
        busy = false;
        _switchTo(_Mode.create);
        return;
      }
      message = 'Could not verify. Check email, password and internet.';
    }

    if (!mounted) return;
    setState(() {
      busy = false;
      error = message ?? '';
    });
  }

  Widget _field(TextEditingController controller, String label,
      {bool pin = true, bool hide = true}) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: TextField(
        controller: controller,
        obscureText: hide,
        maxLength: pin ? 4 : null,
        keyboardType:
        pin ? TextInputType.number : TextInputType.emailAddress,
        inputFormatters: pin ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = mode == _Mode.enter
        ? 'Enter Parent PIN'
        : mode == _Mode.create
        ? 'Create your Parent PIN'
        : 'Verify your account';

    return PopScope(
      // the first PIN must be created; other screens can be closed
      canPop: !widget.create,
      child: Scaffold(
        backgroundColor: const Color(0xFF3C3489),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3C3489),
                      ),
                    ),
                    if (mode == _Mode.create) ...[
                      const SizedBox(height: 8),
                      const Text('Do not share it with your child.'),
                      _field(first, 'PIN'),
                      _field(second, 'Confirm PIN'),
                    ] else if (mode == _Mode.enter)
                      _field(first, 'PIN')
                    else ...[
                        _field(first, 'Email', pin: false, hide: false),
                        _field(second, 'Password', pin: false),
                      ],
                    if (error.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(error,
                          style: const TextStyle(color: Color(0xFFC93636))),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: busy ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFC93636),
                          foregroundColor: Colors.white,
                        ),
                        child: Text(busy ? 'Please wait...' : 'Continue'),
                      ),
                    ),
                    if (mode == _Mode.enter) ...[
                      TextButton(
                        onPressed: () => _switchTo(_Mode.forgot),
                        child: const Text('Forgot PIN?'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: const Text('Cancel'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}