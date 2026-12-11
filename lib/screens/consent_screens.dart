import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/consent_service.dart';

// ── Colors used on these screens ──
const Color _purple = Color(0xFF3C3489);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _pageBg = Color(0xFFF6F4FF);
const Color _green = Color(0xFF0F7A5A);
const Color _red = Color(0xFFC93636); // darker red so white text stays readable
const Color _glass = Color(0x33FFFFFF); // white at 20%
const Color _chip = Color(0xFFEEEDFE);

// TODO: replace with the address parents should write to
const String kSupportContact = 'rushwanth93@gmail.com';

// The privacy notice (version 1.0). Keep every line true to what the app really does,
// and raise ConsentService.noticeVersion (here and on the server) whenever it changes.
const List<List<String>> _noticeItems = [
  ['What we keep', "Your child's name and age, and which videos they watch."],
  ['Study time (optional)', 'How long School Videos lessons are watched, per subject. Off unless you turn it on.'],
  ['Who sees it', 'Only you. Not teachers, not schools. No ads, never sold.'],
];

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
];

String _formatDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

// ─────────────────────────────────────────
// SHARED PIECES
// ─────────────────────────────────────────
class _ConsentHeader extends StatelessWidget {
  final String small;
  final String title;
  final String subtitle;

  const _ConsentHeader({required this.small, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 26),
      decoration: const BoxDecoration(
        color: _purple,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: _glass,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.pop(context),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(small, style: const TextStyle(fontSize: 13, color: Colors.white)),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 14, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "How KidLearn uses your child's data",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
          ),
          const SizedBox(height: 12),
          for (final item in _noticeItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.check_circle_outline_rounded, color: _purple, size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item[0], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
                        const SizedBox(height: 2),
                        Text(
                          item[1],
                          style: const TextStyle(fontSize: 13, height: 1.35, color: _muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SwitchCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _SwitchCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 12, height: 1.35, color: _muted)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: _green,
            activeThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFF7A7694),
            inactiveThumbColor: Colors.white,
          ),
        ],
      ),
    );
  }
}

class _ContactLine extends StatelessWidget {
  const _ContactLine();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Questions or data requests: $kSupportContact',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: _muted),
    );
  }
}

// ─────────────────────────────────────────
// FIRST-TIME CONSENT
// Pops with true when the parent agreed and the choice was saved.
// ─────────────────────────────────────────
class ConsentScreen extends StatefulWidget {
  const ConsentScreen({super.key});

  @override
  State<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends State<ConsentScreen> {
  bool _agreed = false;
  bool _study = false; // off unless the parent turns it on
  bool _saving = false;

  Future<void> _continue() async {
    setState(() => _saving = true);
    final result = await ConsentService.save(studyTracking: _study);
    if (!mounted) return;

    if (result.status != null) {
      Navigator.pop(context, true);
      return;
    }

    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.error ?? 'Could not save. Please try again.'),
        backgroundColor: _red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SingleChildScrollView(
          child: Column(
            children: [
              const _ConsentHeader(
                small: 'Before you continue',
                title: 'Your privacy',
                subtitle: 'Please read this short notice',
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, 16, 20, MediaQuery.of(context).padding.bottom + 24),
                child: Column(
                  children: [
                    const _NoticeCard(),
                    const SizedBox(height: 12),

                    // Agree checkbox (the whole row is tappable)
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _agreed = !_agreed),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Checkbox(
                              value: _agreed,
                              activeColor: _purple,
                              onChanged: (v) => setState(() => _agreed = v ?? false),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'I have read this notice and agree (version ${ConsentService.noticeVersion})',
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),
                    _SwitchCard(
                      title: 'Record study time',
                      subtitle: 'Shows study time in your Parent Dashboard. Change it any time.',
                      value: _study,
                      onChanged: _saving ? null : (v) => setState(() => _study = v),
                    ),

                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: (_agreed && !_saving) ? _continue : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: const Color(0xFFD9D5F0),
                          disabledForegroundColor: _muted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: _saving
                            ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                        )
                            : const Text('Continue', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                      ),
                    ),

                    const SizedBox(height: 12),
                    const _ContactLine(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// PRIVACY AND CONSENT SETTINGS (opened from the Parent Dashboard)
// ─────────────────────────────────────────
class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({super.key});

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  ConsentStatus? _status;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final status = await ConsentService.getStatus();
    if (!mounted) return;
    setState(() {
      _status = status;
      _loading = false;
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // The switch saves straight away as a new consent record
  Future<void> _toggleStudy(bool value) async {
    if (_saving) return;
    setState(() => _saving = true);
    final result = await ConsentService.save(studyTracking: value);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (result.status != null) _status = result.status;
    });
    if (result.error != null) _showMessage(result.error!);
  }

  Future<void> _openConsent() async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (context) => const ConsentScreen()),
    );
    if (!mounted) return;
    _load();
  }

  void _showNotice() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: _pageBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(sheetContext).padding.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Privacy notice (version ${ConsentService.noticeVersion})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 12),
            const _NoticeCard(),
            const SizedBox(height: 12),
            const _ContactLine(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SingleChildScrollView(
          child: Column(
            children: [
              const _ConsentHeader(
                small: 'Parent Dashboard',
                title: 'Privacy and consent',
                subtitle: "Your choices about your child's data",
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, 16, 20, MediaQuery.of(context).padding.bottom + 24),
                child: _loading
                    ? const Padding(
                  padding: EdgeInsets.only(top: 48),
                  child: CircularProgressIndicator(color: _red),
                )
                    : _status == null
                    ? _buildLoadFailed()
                    : _buildSettings(_status!),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadFailed() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          const Text(
            'We could not load your privacy settings.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'Please check your internet and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: _muted),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: _load,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: _purple,
              side: const BorderSide(color: _purple, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Try again', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _buildSettings(ConsentStatus status) {
    final updated = status.updatedAt;
    final agreementText = status.needsConsent
        ? 'You have not agreed to the current privacy notice yet.'
        : 'You agreed to notice version ${status.noticeVersion ?? ConsentService.noticeVersion}'
        '${updated != null ? ' on ${_formatDate(updated)}' : ''}.';

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your agreement', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 4),
              Text(agreementText, style: const TextStyle(fontSize: 13, height: 1.4, color: _muted)),
              if (status.needsConsent) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _openConsent,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _red,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Read and agree', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        _SwitchCard(
          title: 'Record study time',
          subtitle: 'School Videos lessons are timed per subject and shown only to you.',
          value: status.studyTracking,
          // The switch works only after the parent has agreed to the notice
          onChanged: (status.needsConsent || _saving) ? null : _toggleStudy,
        ),
        const SizedBox(height: 12),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: _showNotice,
            style: OutlinedButton.styleFrom(
              foregroundColor: _purple,
              side: const BorderSide(color: _purple, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: const Text('Read the privacy notice', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Delete my child's data", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _muted)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: _chip, borderRadius: BorderRadius.circular(999)),
                child: const Text('Coming soon', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _muted)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _ContactLine(),
      ],
    );
  }
}