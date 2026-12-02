import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'video_player_screen.dart';
import '../screen_time_service.dart';

// ── Colors used on this screen ──
const Color _schoolBlue = Color(0xFF185FA5);
const Color _alertRed = Color(0xFFC93636); // darker red so white text stays readable
const Color _pageBg = Color(0xFFF6F4FF);
const Color _ink = Color(0xFF26215C);
const Color _muted = Color(0xFF5A5878);
const Color _glass = Color(0x33FFFFFF); // white at 20%
const Color _fieldBg = Color(0xFFF1F6FC);
const Color _fieldBorder = Color(0xFFD5E3F3);

// Colors and icon for one lesson category
class _CategoryStyle {
  final Color color;
  final Color bg;
  final IconData icon;
  const _CategoryStyle(this.color, this.bg, this.icon);
}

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
  Timer? _timer;

  // The codes that were actually searched (the text fields can change after)
  String _searchedSchoolId = '';
  String _searchedStandardId = '';

  // Keys used to remember the codes on the phone
  static const String _prefSchoolId = 'saved_school_id';
  static const String _prefClassId = 'saved_class_id';

  // Allows letters, numbers, and underscore only — matches the format
  // used for School ID and Class ID (e.g. R_SCHOOL, SS1998_LKG_B)
  final _idFormatter = FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9_]'));

  // Category colors + icons. Teachers can type any category, so anything
  // not listed here falls back to the Education style.
  static const Map<String, _CategoryStyle> _categoryStyles = {
    'education':  _CategoryStyle(Color(0xFF185FA5), Color(0xFFE6F1FB), Icons.menu_book_rounded),
    'creativity': _CategoryStyle(Color(0xFF993556), Color(0xFFF9E8EF), Icons.palette_rounded),
    'nature':     _CategoryStyle(Color(0xFF3B6D11), Color(0xFFEAF3DE), Icons.eco_rounded),
    'stories':    _CategoryStyle(Color(0xFF854F0B), Color(0xFFFAEEDA), Icons.auto_stories_rounded),
    'music':      _CategoryStyle(Color(0xFF993C1D), Color(0xFFFAECE7), Icons.music_note_rounded),
  };

  _CategoryStyle _styleFor(String category) {
    return _categoryStyles[category.trim().toLowerCase()] ??
        _categoryStyles['education']!;
  }

  @override
  void initState() {
    super.initState();
    _startTimer();
    _restoreSavedCodes();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) async {
      await ScreenTimeService.addSeconds(1);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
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

    final result = await ApiService.getSchoolVideos(schoolId, standardId);
    if (!mounted) return;

    setState(() {
      isLoading = false;
      hasSearched = true;
      _searchedSchoolId = schoolId;
      _searchedStandardId = standardId;
      if (result.isEmpty) {
        isInvalidCode = true;
        videos = [];
      } else {
        isInvalidCode = false;
        videos = result;
      }
    });

    // Only remember codes that actually returned lessons
    if (result.isNotEmpty) {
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

  // Duration can arrive as seconds (new portal uploads) or as text
  // (older rows like "2:30"). Show seconds as m:ss, text as it is.
  String _formatDuration(dynamic d) {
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

  // "SS1998_LKG_B" -> "LKG_B" (drops the school prefix for the small chip)
  String get _classChipLabel {
    final i = _searchedStandardId.indexOf('_');
    if (i == -1 || i == _searchedStandardId.length - 1) {
      return _searchedStandardId;
    }
    return _searchedStandardId.substring(i + 1);
  }

  void _openVideo(dynamic video) {
    _timer?.cancel();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          videoPath: video['url'],
          videoTitle: video['title'],
          isOnline: true,
        ),
      ),
    ).then((_) => _startTimer());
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

              SizedBox(height: 24),

              if (!hasSearched)
                _buildHowItWorks()
              else if (isInvalidCode)
                _buildInvalidState()
              else
                _buildLessons(),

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
            decoration: BoxDecoration(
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
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 24),
                      ),
                    ),
                  ),
                  SizedBox(width: 14),
                  Expanded(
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
                    decoration: BoxDecoration(color: _glass, shape: BoxShape.circle),
                    child: Icon(Icons.school_rounded, color: Colors.white, size: 24),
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
    boxShadow: [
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
      padding: EdgeInsets.all(20),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter your school code',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
          ),
          SizedBox(height: 2),
          Text(
            'Get these from your school or teacher',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _muted),
          ),

          SizedBox(height: 16),
          _buildLabel('School ID'),
          SizedBox(height: 6),
          _buildField(
            controller: _schoolIdController,
            hint: 'e.g. R_SCHOOL',
            action: TextInputAction.next,
          ),

          SizedBox(height: 14),
          _buildLabel('Class ID'),
          SizedBox(height: 6),
          _buildField(
            controller: _standardIdController,
            hint: 'e.g. SS1998_LKG_B',
            action: TextInputAction.search,
            onSubmitted: (_) => _searchVideos(),
          ),

          SizedBox(height: 18),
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
                  ? SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              )
                  : Row(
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
      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: _ink),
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
      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: Color(0xFF66647F),
        ),
        filled: true,
        fillColor: _fieldBg,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        enabledBorder: border(_fieldBorder),
        focusedBorder: border(_schoolBlue),
      ),
    );
  }

  // ── Small card shown after lessons are found ──
  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: _cardDecoration,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Showing lessons for',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _muted),
                ),
                Text(
                  '$_searchedSchoolId · $_searchedStandardId',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
                ),
              ],
            ),
          ),
          SizedBox(width: 12),
          OutlinedButton(
            onPressed: _changeCode,
            style: OutlinedButton.styleFrom(
              minimumSize: Size(0, 44),
              padding: EdgeInsets.symmetric(horizontal: 16),
              foregroundColor: _schoolBlue,
              side: BorderSide(color: _schoolBlue, width: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(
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
      margin: EdgeInsets.symmetric(horizontal: 20),
      padding: EdgeInsets.fromLTRB(18, 18, 18, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How it works',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _schoolBlue),
          ),
          SizedBox(height: 12),
          for (int i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: _schoolBlue, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: TextStyle(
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
      margin: EdgeInsets.symmetric(horizontal: 20),
      padding: EdgeInsets.all(24),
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
            decoration: BoxDecoration(color: Color(0xFFE6F1FB), shape: BoxShape.circle),
            child: Icon(Icons.search_off_rounded, size: 38, color: _schoolBlue),
          ),
          SizedBox(height: 14),
          Text(
            'We could not find that class',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _ink),
          ),
          SizedBox(height: 6),
          Text(
            'Please check the School ID and Class ID and try again.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.35, color: _muted),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // STATE 3 — LESSONS FOUND
  // ─────────────────────────────────────────
  Widget _buildLessons() {
    return Column(
      children: [

        Padding(
          padding: EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${videos.length} lesson${videos.length != 1 ? 's' : ''} found',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _ink),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Color(0xFFE6F1FB),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _classChipLabel,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: _schoolBlue),
                ),
              ),
            ],
          ),
        ),

        for (final video in videos) _buildLessonCard(video),

      ],
    );
  }

  Widget _buildLessonCard(dynamic video) {
    final String title = (video['title'] ?? 'Lesson').toString();
    final String category = (video['category'] ?? 'Education').toString();
    final style = _styleFor(category);
    final duration = _formatDuration(video['duration']);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        elevation: 1,
        shadowColor: Color(0x143C3489),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _openVideo(video),
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Row(
              children: [

                // Category icon tile
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: style.bg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(style.icon, size: 32, color: style.color),
                ),

                SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          color: _ink,
                        ),
                      ),
                      SizedBox(height: 6),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: style.bg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: style.color,
                                ),
                              ),
                            ),
                          ),
                          if (duration.isNotEmpty) ...[
                            SizedBox(width: 8),
                            Text(
                              duration,
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _muted),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 10),

                // Play button
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: _schoolBlue, shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded, size: 28, color: Colors.white),
                ),

              ],
            ),
          ),
        ),
      ),
    );
  }
}