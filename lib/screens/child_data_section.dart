import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../screen_time_service.dart';
import '../services/api_service.dart';
import '../services/privacy_service.dart';

// Shown inside Privacy and consent: delete a child's activity history,
// and where to read the full privacy policy.

const Color _purple = Color(0xFF3C3489);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _red = Color(0xFFC93636);

const String kPrivacyPolicyUrl = 'https://kidlearn-portals.vercel.app/privacy';

class ChildDataSection extends StatefulWidget {
  const ChildDataSection({super.key});

  @override
  State<ChildDataSection> createState() => _ChildDataSectionState();
}

class _ChildDataSectionState extends State<ChildDataSection> {
  List<dynamic> _children = [];
  bool _loading = true;
  int? _busyChildId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final parentId = await ApiService.getParentId();
    final children = await ApiService.getChildren(parentId);
    if (!mounted) return;
    setState(() {
      _children = children;
      _loading = false;
    });
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? _red : _ink,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmDelete(dynamic child) async {
    final name = (child['name'] ?? 'your child').toString();
    final childId = int.tryParse(child['id'].toString());
    if (childId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete activity history?',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
        ),
        content: Text(
          'This deletes the videos $name has watched, the study time in School Videos and the saved '
              "screen-time records. $name's profile (name and age) stays. This cannot be undone.",
          style: const TextStyle(fontSize: 14, height: 1.4, color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel', style: TextStyle(color: _muted, fontWeight: FontWeight.w700)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Delete', style: TextStyle(fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busyChildId = childId);
    final error = await PrivacyService.deleteActivity(childId);

    // The daily screen-time counter lives on this phone, so clear it here too
    if (error == null) await ScreenTimeService.resetToday();

    if (!mounted) return;
    setState(() => _busyChildId = null);
    if (error == null) {
      _showMessage("$name's activity history was deleted");
    } else {
      _showMessage(error, error: true);
    }
  }

  Future<void> _copyPolicyLink() async {
    await Clipboard.setData(const ClipboardData(text: kPrivacyPolicyUrl));
    if (!mounted) return;
    _showMessage('Link copied');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Your child's data", style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 4),
              const Text(
                'Delete what your child has watched and studied. The profile stays.',
                style: TextStyle(fontSize: 13, height: 1.4, color: _muted),
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(color: _red, strokeWidth: 3),
                  ),
                )
              else if (_children.isEmpty)
                const Text('No child profile yet.', style: TextStyle(fontSize: 13, color: _muted))
              else
                for (final child in _children)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            (child['name'] ?? 'Child').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: _ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _busyChildId == null ? () => _confirmDelete(child) : null,
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 44),
                            foregroundColor: _red,
                            side: const BorderSide(color: _red, width: 2),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: _busyChildId.toString() == child['id'].toString()
                              ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: _red, strokeWidth: 2),
                          )
                              : const Text('Delete activity history', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Full privacy policy', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 4),
              const SelectableText(kPrivacyPolicyUrl, style: TextStyle(fontSize: 13, color: _purple)),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _copyPolicyLink,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  foregroundColor: _purple,
                  side: const BorderSide(color: _purple, width: 2),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Copy link', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}