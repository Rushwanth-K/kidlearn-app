import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'video_player_screen.dart';
import 'school_lesson_screens.dart';
import '../services/consent_service.dart';
import 'consent_screens.dart';
import 'school_events_screen.dart';

// ── Colors used on this screen ──
const Color _schoolBlue = Color(0xFF185FA5);
const Color _alertRed = Color(0xFFC93636); // darker red so white text stays readable
const Color _pageBg = Color(0xFFF6F4FF);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _glass = Color(0x33FFFFFF); // white at 20%
const Color _fieldBg = Color(0xFFF1F6FC);
const Color _fieldBorder = Color(0xFFD5E3F3);

class SchoolVideosScreen extends StatefulWidget {
  const SchoolVideosScreen({super.key});

  @override
  State<SchoolVideosScreen> createState() => _SchoolVideosScreenState();
}

class _SchoolVideosScreenState extends State<SchoolVideosScreen> {

// ── Controllers for input fields ──
final TextEditingController _schoolIdController = TextEditingController();
final TextEditingController _standardIdController = TextEditingController();

List<dynamic> videos = [];
bool isLoading = false;
bool hasSearched = false;
bool isInvalidCode = false;
int eventCount = 0; // approved activities for the searched class
String _query = ''; // lesson search text

// The codes that were actually searched (the text fields can change after)
String _searchedSchoolId = '';
String _searchedStandardId = '';

// Keys used to remember the codes on the phone
static const String _prefSchoolId = 'saved_school_id';
static const String _prefClassId = 'saved_class_id';

// Allows letters, numbers, and underscore only — matches the format
// used for School ID and Class ID (e.g. R_SCHOOL, SS1998_LKG_B)
final _idFormatter = FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_]'));

  @override
  void initState() {
    super.initState();
    _startWithConsent();
  }

// Parents must agree to the privacy notice before using School Videos.
// If the check cannot be made (no internet), lessons still open: the server
// keeps study tracking off until the parent has agreed.
  Future<void> _startWithConsent() async {
    final status = await ConsentService.getStatus();
    if (!mounted) return;

    if (status != null && status.needsConsent) {
      final agreed = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (context) => const ConsentScreen()),
      );
      if (!mounted) return;
      if (agreed != true) {
        // The parent backed out without agreeing: leave School Videos
        Navigator.pop(context);
        return;
      }
    }

    _restoreSavedCodes();
  }

@override
void dispose() {
_schoolIdController.dispose();
_standardIdController.dispose();
super.dispose();
}

// Remembers the codes so the parent does not have to type them every time
Future<void> _saveCodes(String schoolId, String standardId) async {
final prefs = await SharedPreferences.getInstance();
await prefs.setString(_prefSchoolId, schoolId);
await prefs.setString(_prefClassId, standardId);
}

// When the screen opens: if codes were saved, fill the fields and search straight away
Future<void> _restoreSavedCodes() async {
final prefs = await SharedPreferences.getInstance();
final savedSchool = prefs.getString(_prefSchoolId);
final savedClass = prefs.getString(_prefClassId);
if (savedSchool == null || savedClass == null || !mounted) return;
_schoolIdController.text = savedSchool;
_standardIdController.text = savedClass;
_searchVideos();
}

// Only letters, numbers, and underscore allowed — no fixed length
bool _isValidId(String value) {
return RegExp(r'^[A-Za-z0-9_]+$').hasMatch(value);
}

Future<void> _searchVideos() async {
final schoolId = _schoolIdController.text.trim();
final standardId = _standardIdController.text.trim();

// ── Validation ──
if (schoolId.isEmpty || !_isValidId(schoolId)) {
_showError('Please enter a valid School ID (letters, numbers, underscore)');
return;
}
if (standardId.isEmpty || !_isValidId(standardId)) {
_showError('Please enter a valid Class ID (letters, numbers, underscore)');
return;
}

FocusScope.of(context).unfocus();

setState(() {
isLoading = true;
hasSearched = false;
isInvalidCode = false;
videos = [];
});

  final lessonsFuture = ApiService.getSchoolVideos(schoolId, standardId);
  final eventsFuture = ApiService.getSchoolEvents(schoolId, standardId);
  final result = await lessonsFuture;
  final events = await eventsFuture;
  final hasEvents = events != null && events.isNotEmpty;
if (!mounted) return;

setState(() {
isLoading = false;
hasSearched = true;
_searchedSchoolId = schoolId;
_query = '';
_searchedStandardId = standardId;
eventCount = events?.length ?? 0;
if (result.isEmpty && !hasEvents) {
isInvalidCode = true;
videos = [];
} else {
isInvalidCode = false;
videos = result;
}
});

// Only remember codes that actually returned lessons
  if (result.isNotEmpty || hasEvents) {
_saveCodes(schoolId, standardId);
}
}

void _showError(String message) {
ScaffoldMessenger.of(context).showSnackBar(
SnackBar(
content: Text(message),
backgroundColor: _alertRed,
behavior: SnackBarBehavior.floating,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
),
);
}

// Back to the code card, keeping what the parent typed
void _changeCode() {
setState(() {
hasSearched = false;
isInvalidCode = false;
videos = [];
});
}

// "SS1998_LKG_B" -> "LKG_B" (drops the school prefix for the small chip)
String get _classChipLabel {
final i = _searchedStandardId.indexOf('_');
if (i == -1 || i == _searchedStandardId.length - 1) {
return _searchedStandardId;
}
return _searchedStandardId.substring(i + 1);
}

// Used by the lesson list screen. School lessons are study time: they are not
// counted toward the daily play limit. The player measures the real watching
// time and saves it, using the lesson id passed here.
void _openVideo(dynamic video) {
final rawId = video['id'];
final int? lessonId = rawId is int ? rawId : int.tryParse(rawId.toString());

Navigator.push(
context,
MaterialPageRoute(
builder: (context) => VideoPlayerScreen(
videoPath: video['url'],
videoTitle: video['title'],
isOnline: true,
schoolVideoId: lessonId,
),
),
);
}

// Subject card tapped -> Pre-learn / Post-learn screen
void _openSubject(SubjectGroup group) {
Navigator.push(
context,
MaterialPageRoute(
builder: (context) => SchoolStageScreen(
subject: group,
onOpenVideo: _openVideo,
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
// The page scrolls, so the keyboard can never cause an overflow error
body: SingleChildScrollView(
keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
child: Column(
children: [

_buildHeaderWithCard(),

const SizedBox(height: 24),

if (!hasSearched)
_buildHowItWorks()
else if (isInvalidCode)
_buildInvalidState()
else
_buildSubjects(),

SizedBox(height: MediaQuery.of(context).padding.bottom + 28),
],
),
),
),
);
}

// ─────────────────────────────────────────
// BLUE HEADER + CARD THAT OVERLAPS IT
// ─────────────────────────────────────────
Widget _buildHeaderWithCard() {
final topPad = MediaQuery.of(context).padding.top;
final blueHeight = topPad + 176;
final showSummary = hasSearched && !isInvalidCode;

return Stack(
children: [

Positioned(
top: 0,
left: 0,
right: 0,
height: blueHeight,
child: Container(
padding: EdgeInsets.fromLTRB(20, topPad + 16, 20, 0),
decoration: const BoxDecoration(
color: _schoolBlue,
borderRadius: BorderRadius.only(
bottomLeft: Radius.circular(32),
bottomRight: Radius.circular(32),
),
),
child: Align(
alignment: Alignment.topCenter,
child: Row(
children: [
// Back button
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
'School Videos',
style: TextStyle(
fontSize: 26,
fontWeight: FontWeight.w800,
height: 1.1,
color: Colors.white,
),
),
Text(
'Lessons from your teacher',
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
child: const Icon(Icons.school_rounded, color: Colors.white, size: 24),
),
],
),
),
),
),

// The card sits on top of the lower part of the blue header
Padding(
padding: EdgeInsets.fromLTRB(20, blueHeight - 84, 20, 0),
child: showSummary ? _buildSummaryCard() : _buildCodeCard(),
),

],
);
}

BoxDecoration get _cardDecoration => BoxDecoration(
color: Colors.white,
borderRadius: BorderRadius.circular(24),
boxShadow: const [
BoxShadow(
color: Color(0x2E185FA5),
blurRadius: 18,
offset: Offset(0, 6),
),
],
);

// ── Card with the two code fields ──
Widget _buildCodeCard() {
return Container(
width: double.infinity,
padding: const EdgeInsets.all(20),
decoration: _cardDecoration,
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Enter your school code',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
),
const SizedBox(height: 2),
const Text(
'Get these from your school or teacher',
style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _muted),
),

const SizedBox(height: 16),
_buildLabel('School ID'),
const SizedBox(height: 6),
_buildField(
controller: _schoolIdController,
hint: 'e.g. R_SCHOOL',
action: TextInputAction.next,
),

const SizedBox(height: 14),
_buildLabel('Class ID'),
const SizedBox(height: 6),
_buildField(
controller: _standardIdController,
hint: 'e.g. SS1998_LKG_B',
action: TextInputAction.search,
onSubmitted: (_) => _searchVideos(),
),

const SizedBox(height: 18),
SizedBox(
width: double.infinity,
height: 56,
child: ElevatedButton(
onPressed: isLoading ? null : _searchVideos,
style: ElevatedButton.styleFrom(
backgroundColor: _alertRed,
foregroundColor: Colors.white,
disabledBackgroundColor: _alertRed.withValues(alpha: 0.7),
elevation: 0,
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
),
child: isLoading
? const SizedBox(
width: 24,
height: 24,
child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
)
: const Row(
mainAxisAlignment: MainAxisAlignment.center,
children: [
Icon(Icons.search_rounded, size: 24, color: Colors.white),
SizedBox(width: 8),
Text(
'Find Videos',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
),
],
),
),
),
],
),
);
}

Widget _buildLabel(String text) {
return Text(
text,
style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink),
);
}

Widget _buildField({
required TextEditingController controller,
required String hint,
required TextInputAction action,
ValueChanged<String>? onSubmitted,
}) {
OutlineInputBorder border(Color c) => OutlineInputBorder(
borderRadius: BorderRadius.circular(14),
borderSide: BorderSide(color: c, width: 2),
);

return TextField(
controller: controller,
keyboardType: TextInputType.text,
textCapitalization: TextCapitalization.characters,
textInputAction: action,
inputFormatters: [_idFormatter],
onSubmitted: onSubmitted,
style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _ink),
decoration: InputDecoration(
hintText: hint,
hintStyle: const TextStyle(
fontSize: 18,
fontWeight: FontWeight.w700,
color: Color(0xFF66647F),
),
filled: true,
fillColor: _fieldBg,
contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
enabledBorder: border(_fieldBorder),
focusedBorder: border(_schoolBlue),
),
);
}

// ── Small card shown after lessons are found ──
Widget _buildSummaryCard() {
return Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
decoration: _cardDecoration,
child: Row(
children: [
Expanded(
child: Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
const Text(
'Showing lessons for',
style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _muted),
),
Text(
'$_searchedSchoolId · $_searchedStandardId',
maxLines: 1,
overflow: TextOverflow.ellipsis,
style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
),
],
),
),
const SizedBox(width: 12),
OutlinedButton(
onPressed: _changeCode,
style: OutlinedButton.styleFrom(
minimumSize: const Size(0, 44),
padding: const EdgeInsets.symmetric(horizontal: 16),
foregroundColor: _schoolBlue,
side: const BorderSide(color: _schoolBlue, width: 2),
shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
),
child: const Text(
'Change',
style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
),
),
],
),
);
}

  // ─────────────────────────────────────────
  // STATE 1 — HOW IT WORKS
  // ─────────────────────────────────────────
  Widget _buildHowItWorks() {
    final steps = [
      'Ask your teacher for the School ID and Class ID',
      'Type them in above and tap Find Videos',
      'Watch the lessons made for your class',
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How it works',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _schoolBlue),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: const BoxDecoration(color: _schoolBlue, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                        color: _ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // STATE 2 — INVALID CODE
  // ─────────────────────────────────────────
  Widget _buildInvalidState() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(24),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(color: Color(0xFFE6F1FB), shape: BoxShape.circle),
            child: const Icon(Icons.search_off_rounded, size: 38, color: _schoolBlue),
          ),
          const SizedBox(height: 14),
          const Text(
            'We could not find that class',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
          ),
          const SizedBox(height: 6),
          const Text(
            'Please check the School ID and Class ID and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35, color: _muted),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // STATE 3 — SUBJECTS (lessons grouped on the phone)
  // ─────────────────────────────────────────
  // Activities card on top, then the lesson subjects (if the class has lessons)
  Widget _buildSubjects() {
    return Column(
      children: [
        if (eventCount > 0) _buildActivitiesCard(),
        if (videos.isEmpty)
          _buildNoLessonsNote()
        else ...[
          _buildSearchBox(),
          if (_query.trim().isEmpty) _buildLessonSubjects() else _buildSearchResults(),
        ],
      ],
    );
  }

  void _openEvents() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SchoolEventsScreen(
          schoolId: _searchedSchoolId,
          standardId: _searchedStandardId,
        ),
      ),
    );
  }

  Widget _buildActivitiesCard() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 1,
        shadowColor: const Color(0x143C3489),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: _openEvents,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF3C3489),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.celebration_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'School Activities',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
                      ),
                      Text(
                        'Annual Day, Sports Day and more',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1FB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    eventCount == 1 ? '1 activity' : '$eventCount activities',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _schoolBlue),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _schoolBlue, size: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
  Widget _buildSearchBox() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: TextField(
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
          hintText: 'Search lessons or subjects',
          prefixIcon: const Icon(Icons.search_rounded, color: _schoolBlue),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    final q = _query.trim().toLowerCase();
    final found = videos
        .where((v) => '${v['title']} ${v['category']}'.toLowerCase().contains(q))
        .toList();

    if (found.isEmpty) {
      return const Text('No lessons match.', style: TextStyle(color: _muted));
    }

    return Column(
      children: [
        for (final v in found)
          Card(
            color: Colors.white,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: ListTile(
              leading: const Icon(Icons.play_circle_fill_rounded, color: _schoolBlue),
              title: Text('${v['title']}'),
              subtitle: Text(
                '${v['category']} · ${v['lesson_stage'] == 'postlearn' ? 'Post-learn' : 'Pre-learn'}',
              ),
              onTap: () => _openVideo(v),
            ),
          ),
      ],
    );
  }
  Widget _buildNoLessonsNote() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(18),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Text(
        'No lessons for this class yet.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _muted),
      ),
    );
  }

  Widget _buildLessonSubjects() {
    final groups = groupBySubject(videos);

    return Column(
      children: [

        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                countLabel(groups.length, 'subject'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _ink),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F1FB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _classChipLabel,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _schoolBlue),
                ),
              ),
            ],
          ),
        ),

        for (final group in groups) _buildSubjectCard(group),

      ],
    );
  }

  Widget _buildSubjectCard(SubjectGroup group) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 1,
        shadowColor: const Color(0x143C3489),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openSubject(group),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [

                // First letter of the subject
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _schoolBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    group.name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Text(
                    group.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
                  ),
                ),

                const SizedBox(width: 8),

                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1FB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    countLabel(group.total, 'lesson'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _schoolBlue),
                  ),
                ),

                const Icon(Icons.chevron_right_rounded, color: _schoolBlue, size: 24),

              ],
            ),
          ),
        ),
      ),
    );
  }
}