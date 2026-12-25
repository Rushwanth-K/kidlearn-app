import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'home_screen.dart';
import 'child_profile_screen.dart';

// ── Colors used on the login and register screens ──
const Color _purple = Color(0xFF3C3489);
const Color _purpleDark = Color(0xFF26215C);
const Color _red = Color(0xFFC93636); // darker red so white text stays readable
const Color _pageBg = Color(0xFFF6F4FF);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _fieldBg = Color(0xFFF3F1FB);
const Color _fieldBorder = Color(0xFFDDD9F3);

// ─────────────────────────────────────────
// LOGIN SCREEN
// ─────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final emailController    = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading    = false;
  bool showPassword = false;
  String errorMessage = '';

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _goToRegister() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const RegisterScreen()),
    );
  }

  Future<void> handleLogin() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() => errorMessage = 'Please fill in all fields');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() { isLoading = true; errorMessage = ''; });

    final result = await ApiService.login(email, password);
    if (!mounted) return;

    if (result['token'] != null) {
      final parentId = result['parent']['id'];

      // null means the request failed (no internet / server waking up).
      // [] means this parent really has no child profile yet.
      final children = await ApiService.getChildrenOrNull(parentId);
      if (!mounted) return;

      if (children != null && children.isEmpty) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => ChildProfileScreen(parentId: parentId),
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
      }
    } else {
      setState(() {
        isLoading = false;
        errorMessage = result['error'] ?? 'Login failed. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      isLoginTab: true,
      onOtherTab: _goToRegister,
      card: _cardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 2),
            const Text(
              'Sign in to your parent account',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _muted),
            ),
            const SizedBox(height: 18),

            _AuthField(
              label: 'Email',
              controller: emailController,
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            _AuthField(
              label: 'Password',
              controller: passwordController,
              hint: 'Enter your password',
              icon: Icons.lock_outline_rounded,
              obscure: !showPassword,
              action: TextInputAction.done,
              onSubmitted: (_) => handleLogin(),
              trailing: IconButton(
                tooltip: showPassword ? 'Hide password' : 'Show password',
                icon: Icon(
                  showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: _muted,
                  size: 22,
                ),
                onPressed: () => setState(() => showPassword = !showPassword),
              ),
            ),

            if (errorMessage.isNotEmpty) ...[
              const SizedBox(height: 14),
              _MessageBanner(text: errorMessage, isError: true),
            ],

            const SizedBox(height: 20),
            _PrimaryButton(
              label: 'Login to KidLearn',
              isLoading: isLoading,
              onPressed: handleLogin,
            ),
          ],
        ),
      ),
      footer: _AuthFooterLink(
        prefix: 'Don’t have an account? ',
        action: 'Register here',
        onTap: _goToRegister,
      ),
    );
  }
}

// ─────────────────────────────────────────
// REGISTER SCREEN
// ─────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {

  final nameController     = TextEditingController();
  final emailController    = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading    = false;
  bool showPassword = false;
  String errorMessage   = '';
  String successMessage = '';

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _goToLogin() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  Future<void> handleRegister() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => errorMessage = 'Please fill in all fields');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() { isLoading = true; errorMessage = ''; successMessage = ''; });

    final result = await ApiService.register(name, email, password);
    if (!mounted) return;

    setState(() => isLoading = false);

    if (result['parentId'] != null) {
      setState(() => successMessage = 'Account created! You can now login.');
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;
      _goToLogin();
    } else {
      setState(() {
        errorMessage = result['error'] ?? 'Registration failed. Try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AuthLayout(
      isLoginTab: false,
      onOtherTab: _goToLogin,
      card: _cardBox(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create account',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 2),
            const Text(
              'Register as a parent to get started',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _muted),
            ),
            const SizedBox(height: 16),

            _AuthField(
              label: 'Full name',
              controller: nameController,
              hint: 'Enter your full name',
              icon: Icons.person_outline_rounded,
              keyboardType: TextInputType.name,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            _AuthField(
              label: 'Email',
              controller: emailController,
              hint: 'you@example.com',
              icon: Icons.mail_outline_rounded,
              keyboardType: TextInputType.emailAddress,
              action: TextInputAction.next,
            ),
            const SizedBox(height: 14),
            _AuthField(
              label: 'Password',
              controller: passwordController,
              hint: 'Create a password',
              icon: Icons.lock_outline_rounded,
              obscure: !showPassword,
              action: TextInputAction.done,
              onSubmitted: (_) => handleRegister(),
              trailing: IconButton(
                tooltip: showPassword ? 'Hide password' : 'Show password',
                icon: Icon(
                  showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: _muted,
                  size: 22,
                ),
                onPressed: () => setState(() => showPassword = !showPassword),
              ),
            ),

            if (errorMessage.isNotEmpty) ...[
              const SizedBox(height: 14),
              _MessageBanner(text: errorMessage, isError: true),
            ],
            if (successMessage.isNotEmpty) ...[
              const SizedBox(height: 14),
              _MessageBanner(text: successMessage, isError: false),
            ],

            const SizedBox(height: 20),
            _PrimaryButton(
              label: 'Create Account',
              isLoading: isLoading,
              onPressed: handleRegister,
            ),
          ],
        ),
      ),
      footer: _AuthFooterLink(
        prefix: 'Already have an account? ',
        action: 'Login here',
        onTap: _goToLogin,
      ),
    );
  }
}

// ─────────────────────────────────────────
// SHARED PIECES (used by both screens)
// ─────────────────────────────────────────

// White card with a soft shadow
Widget _cardBox({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x293C3489),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    ),
    child: child,
  );
}

// Purple header (logo, name, Login/Register switch) with the card
// overlapping its lower edge, and a footer link underneath
class _AuthLayout extends StatelessWidget {
  final bool isLoginTab;
  final VoidCallback onOtherTab;
  final Widget card;
  final Widget footer;

  const _AuthLayout({
    required this.isLoginTab,
    required this.onOtherTab,
    required this.card,
    required this.footer,
  });

  Widget _tab(String label, bool selected, VoidCallback? onTap) {
    return Expanded(
      child: Material(
        color: selected ? _red : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                  color: selected ? Colors.white : const Color(0xFFD9D6F5),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            children: [

              // ── Purple header ──
              Container(
                width: double.infinity,
                color: _purple,
                padding: EdgeInsets.fromLTRB(24, topPad + 24, 24, 28),
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE24B4A),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(Icons.play_circle_rounded, color: Colors.white, size: 42),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'KidLearn',
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'Safe videos for your child',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD9D6F5),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _purpleDark,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          _tab('Login', isLoginTab, isLoginTab ? null : onOtherTab),
                          _tab('Register', !isLoginTab, isLoginTab ? onOtherTab : null),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Rounded purple edge, with the card sitting on top of it ──
              Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 64,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: _purple,
                        borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(32),
                          bottomRight: Radius.circular(32),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: card,
                  ),
                ],
              ),

              const SizedBox(height: 18),
              footer,
              SizedBox(height: bottomPad + 24),
            ],
          ),
        ),
      ),
    );
  }
}

// Label above a rounded input with a leading icon
class _AuthField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final Widget? trailing;
  final TextInputType keyboardType;
  final TextInputAction action;
  final ValueChanged<String>? onSubmitted;

  const _AuthField({
    required this.label,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.trailing,
    this.keyboardType = TextInputType.text,
    this.action = TextInputAction.next,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: 2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: action,
          onSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF66647F),
            ),
            prefixIcon: Icon(icon, color: _red, size: 22),
            suffixIcon: trailing,
            filled: true,
            fillColor: _fieldBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: border(_fieldBorder),
            focusedBorder: border(_purple),
          ),
        ),
      ],
    );
  }
}

// Red or green box for error / success text
class _MessageBanner extends StatelessWidget {
  final String text;
  final bool isError;

  const _MessageBanner({required this.text, required this.isError});

  @override
  Widget build(BuildContext context) {
    final Color bg = isError ? const Color(0xFFFFEBEB) : const Color(0xFFE1F5EE);
    final Color fg = isError ? const Color(0xFFB3261E) : const Color(0xFF085041);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

// Big solid red button with a loading spinner
class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _red.withValues(alpha: 0.7),
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: isLoading
            ? const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
        )
            : Text(
          label,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
  }
}

// "Don't have an account? Register here" style link
class _AuthFooterLink extends StatelessWidget {
  final String prefix;
  final String action;
  final VoidCallback onTap;

  const _AuthFooterLink({
    required this.prefix,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: RichText(
            text: TextSpan(
              text: prefix,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _muted),
              children: [
                TextSpan(
                  text: action,
                  style: const TextStyle(fontWeight: FontWeight.w800, color: _red),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}