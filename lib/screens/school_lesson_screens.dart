import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ── Colors shared by the School Videos screens ──
const Color kSchoolBlue = Color(0xFF185FA5); // header colour (change here to restyle)
const Color kSchoolGreen = Color(0xFF0F7A5A);
const Color kSchoolInk = Color(0xFF26215C);
const Color kSchoolMuted = Color(0xFF5A5878);
const Color kSchoolBg = Color(0xFFF6F4FF);
const Color _glass = Color(0x33FFFFFF); // white at 20%

// Called when the child taps a lesson. The School Videos screen provides it,
// so the screen-time timer logic stays in one place.
typedef OpenVideoCallback = void Function(dynamic video);

// ─────────────────────────────────────────
// GROUPING HELPERS (done on the phone)
// ─────────────────────────────────────────

// Anything that is not exactly 'postlearn' counts as pre-learn
String lessonStageOf(dynamic video) {
  final s = (video['lesson_stage'] ?? '').toString().trim().toLowerCase();
  return s == 'postlearn' ? 'postlearn' : 'prelearn';
}

// Duration can arrive as seconds (new portal uploads) or as text
// (older rows like "2:30"). Show seconds as m:ss, text as it is.
String formatLessonDuration(dynamic d) {
  if (d == null) return '';
  int? secs;
  if (d is num) {
    secs = d.toInt();
  } else {
    secs = int.tryParse(d.toString().trim());
  }
  if (secs == null) return d.toString();
  final m = secs ~/ 60;
  final s = (secs % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

String countLabel(int n, String noun) => '$n $noun${n == 1 ? '' : 's'}';

// One subject with its pre-learn and post-learn lessons
class SubjectGroup {
  final String name;
  final List<dynamic> preLearn = [];
  final List<dynamic> postLearn = [];
  SubjectGroup(this.name);

  int get total => preLearn.length + postLearn.length;
}

// Groups all lessons of a class by subject (the 'category' column).
// Capitals and extra spaces are ignored, and subjects are sorted A-Z.
List<SubjectGroup> groupBySubject(List<dynamic> videos) {
  final Map<String, SubjectGroup> groups = {};

  for (final v in videos) {
    var name = (v['category'] ?? '')
        .toString()
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    if (name.isEmpty) name = 'Other';

    final group = groups.putIfAbsent(name.toLowerCase(), () => SubjectGroup(name));
    if (lessonStageOf(v) == 'postlearn') {
      group.postLearn.add(v);
    } else {
      group.preLearn.add(v);
    }
  }

  final list = groups.values.toList();
  list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return list;
}

// ─────────────────────────────────────────
// SHARED HEADER (back button + title)
// ─────────────────────────────────────────
class SchoolHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const SchoolHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 28),
      decoration: const BoxDecoration(
        color: kSchoolBlue,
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
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFDCEBFA),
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

// ─────────────────────────────────────────
// SCREEN 2 — PRE-LEARN / POST-LEARN
// ─────────────────────────────────────────
class SchoolStageScreen extends StatelessWidget {
  final SubjectGroup subject;
  final OpenVideoCallback onOpenVideo;

  const SchoolStageScreen({
    super.key,
    required this.subject,
    required this.onOpenVideo,
  });

  void _openList(
      BuildContext context, String title, String hint, List<dynamic> videos) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SchoolLessonListScreen(
          title: '${subject.name} · $title',
          subtitle: hint,
          videos: videos,
          onOpenVideo: onOpenVideo,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kSchoolBg,
        body: Column(
          children: [
            SchoolHeader(
              title: subject.name,
              subtitle: countLabel(subject.total, 'lesson'),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                    20, 24, 20, MediaQuery.of(context).padding.bottom + 24),
                children: [
                  _StageCard(
                    title: 'Pre-learn',
                    hint: 'Watch before class',
                    color: kSchoolBlue,
                    icon: Icons.visibility_rounded,
                    count: subject.preLearn.length,
                    onTap: () => _openList(
                        context, 'Pre-learn', 'Watch before class', subject.preLearn),
                  ),
                  const SizedBox(height: 16),
                  _StageCard(
                    title: 'Post-learn',
                    hint: 'Revise after class',
                    color: kSchoolGreen,
                    icon: Icons.replay_rounded,
                    count: subject.postLearn.length,
                    onTap: () => _openList(
                        context, 'Post-learn', 'Revise after class', subject.postLearn),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  final String title;
  final String hint;
  final Color color;
  final IconData icon;
  final int count;
  final VoidCallback onTap;

  const _StageCard({
    required this.title,
    required this.hint,
    required this.color,
    required this.icon,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool empty = count == 0;

    return Opacity(
      opacity: empty ? 0.6 : 1,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: empty ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(color: _glass, shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hint,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _glass,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          empty ? 'No videos yet' : countLabel(count, 'video'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!empty)
                  const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// SCREEN 3 — LESSON LIST
// ─────────────────────────────────────────
class SchoolLessonListScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<dynamic> videos;
  final OpenVideoCallback onOpenVideo;

  const SchoolLessonListScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.videos,
    required this.onOpenVideo,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: kSchoolBg,
        body: Column(
          children: [
            SchoolHeader(title: title, subtitle: subtitle),
            Expanded(
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20, MediaQuery.of(context).padding.bottom + 24),
                itemCount: videos.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _buildLessonCard(videos[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLessonCard(dynamic video) {
    final String lessonTitle = (video['title'] ?? 'Lesson').toString();
    final String duration = formatLessonDuration(video['duration']);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 1,
      shadowColor: const Color(0x143C3489),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => onOpenVideo(video),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 96,
                height: 60,
                decoration: BoxDecoration(
                  color: kSchoolInk,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lessonTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        color: kSchoolInk,
                      ),
                    ),
                    if (duration.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        duration,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: kSchoolMuted,
                        ),
                      ),
                    ],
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