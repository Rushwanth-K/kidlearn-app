import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'video_player_screen.dart';

// ── Colors used on this screen (same as the School Videos screen) ──
const Color _schoolBlue = Color(0xFF185FA5);
const Color _pageBg = Color(0xFFF6F4FF);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _glass = Color(0x33FFFFFF); // white at 20%
const Color _alertRed = Color(0xFFC93636);

// ── The kinds of activity, with an icon and a colour each ──
class _EventType {
  final String value;
  final String label;
  final IconData icon;
  final Color color;
  const _EventType(this.value, this.label, this.icon, this.color);
}

const List<_EventType> _eventTypes = [
  _EventType('annual_day', 'Annual Day', Icons.celebration_rounded, Color(0xFF3C3489)),
  _EventType('sports_day', 'Sports Day', Icons.emoji_events_rounded, Color(0xFF0F7A5A)),
  _EventType('celebration', 'Celebration', Icons.cake_rounded, Color(0xFFC93636)),
  _EventType('competition', 'Competition', Icons.military_tech_rounded, Color(0xFF185FA5)),
  _EventType('field_trip', 'Field Trip', Icons.directions_bus_rounded, Color(0xFF0B7285)),
  _EventType('other', 'Other', Icons.event_rounded, Color(0xFF5A5878)),
];

_EventType _typeOf(String? value) {
  return _eventTypes.firstWhere(
        (t) => t.value == value,
    orElse: () => _eventTypes.last,
  );
}

const List<String> _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

// '2026-12-18' -> '18 Dec 2026'
String _formatDate(String? text) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text ?? '');
  if (m == null) return '';
  final month = int.parse(m.group(2)!);
  if (month < 1 || month > 12) return '';
  return '${int.parse(m.group(3)!)} ${_months[month - 1]} ${m.group(1)}';
}

// 130 -> '2 min 10 s'
String _formatLength(dynamic seconds) {
  final total = seconds is num ? seconds.toInt() : 0;
  final m = total ~/ 60;
  final s = total % 60;
  return m > 0 ? '$m min $s s' : '$s s';
}

class SchoolEventsScreen extends StatefulWidget {
  final String schoolId;
  final String standardId;

  const SchoolEventsScreen({
    super.key,
    required this.schoolId,
    required this.standardId,
  });

  @override
  State<SchoolEventsScreen> createState() => _SchoolEventsScreenState();
}

class _SchoolEventsScreenState extends State<SchoolEventsScreen> {
  List<dynamic> _events = [];
  bool _isLoading = true;
  bool _failed = false;
  String? _selectedType; // null means "All"

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _failed = false;
    });

    final result = await ApiService.getSchoolEvents(widget.schoolId, widget.standardId);
    if (!mounted) return;

    setState(() {
      _isLoading = false;
      if (result == null) {
        _failed = true;
      } else {
        _events = result;
      }
    });
  }

  // Activity videos are not lessons: no schoolVideoId, so no study time is tracked
  void _openEvent(dynamic event) {
    final url = event['url'];
    if (url is! String || url.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          videoPath: url,
          videoTitle: (event['title'] ?? 'Activity').toString(),
          isOnline: true,
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 24),
      decoration: const BoxDecoration(
        color: _schoolBlue,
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
          const Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'School Activities',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Events from your school',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFDCEBFA),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(color: _glass, shape: BoxShape.circle),
            child: const Icon(Icons.celebration_rounded, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: _schoolBlue));
    }

    if (_failed) {
      return _buildMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Could not load activities',
        text: 'Please check your internet and try again.',
        showRetry: true,
      );
    }

    if (_events.isEmpty) {
      return _buildMessage(
        icon: Icons.celebration_rounded,
        title: 'No activities yet',
        text: "Your school's events will appear here after the school approves them.",
        showRetry: false,
      );
    }

    final shown = _selectedType == null
        ? _events
        : _events.where((e) => e['event_type'] == _selectedType).toList();

    // Only offer filters for the kinds of activity that really exist
    final presentTypes = _eventTypes
        .where((t) => _events.any((e) => e['event_type'] == t.value))
        .toList();

    return RefreshIndicator(
      color: _schoolBlue,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.of(context).padding.bottom + 24,
        ),
        children: [
          if (presentTypes.length > 1) _buildFilters(presentTypes),
          for (final event in shown) _buildCard(event),
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              "Shared by your school with parents' consent.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _muted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters(List<_EventType> types) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _buildChip('All', _selectedType == null, () {
              setState(() => _selectedType = null);
            }),
            for (final t in types)
              _buildChip(t.label, _selectedType == t.value, () {
                setState(() => _selectedType = t.value);
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? _schoolBlue : Colors.white,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? _schoolBlue : const Color(0xFFD5E3F3),
                width: 2,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : _ink,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(dynamic e) {
    final type = _typeOf(e['event_type']?.toString());
    final title = (e['title'] ?? '').toString();
    final date = _formatDate(e['event_date']?.toString());
    final audience = e['standard_id'] == null ? 'Whole school' : 'Your class';
    final length = _formatLength(e['duration']);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 1,
        shadowColor: const Color(0x143C3489),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openEvent(e),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: type.color,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(type.icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        date.isEmpty ? type.label : '${type.label} · $date',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _muted,
                        ),
                      ),
                      Text(
                        '$audience · $length',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.play_circle_fill_rounded, color: _schoolBlue, size: 34),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Used for the offline state and for "no activities yet"
  Widget _buildMessage({
    required IconData icon,
    required String title,
    required String text,
    required bool showRetry,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(color: Color(0xFFE6F1FB), shape: BoxShape.circle),
              child: Icon(icon, size: 38, color: _schoolBlue),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
            ),
            const SizedBox(height: 6),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: _muted,
              ),
            ),
            if (showRetry) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _load,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _alertRed,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: const Text(
                    'Try again',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}