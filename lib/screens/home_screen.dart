import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'dart:math' as math;
import 'online_screen.dart';
import 'offline_screen.dart';
import 'parent_dashboard_screen.dart';
import 'locked_screen.dart';
import 'parent_pin_screens.dart';
import '../screen_time_service.dart';
import '../services/api_service.dart';
import 'school_videos_screen.dart';

// ── Colors used on this screen ──
const Color _brandPurple = Color(0xFF3C3489);
const Color _brandRed = Color(0xFFE24B4A);
const Color _pageBg = Color(0xFFF6F4FF);
const Color _onlineRed = Color(0xFFC93636);   // slightly darker red so white text stays readable
const Color _offlineGreen = Color(0xFF0F7A5A);
const Color _schoolBlue = Color(0xFF185FA5);  // same blue as the School Videos screen
const Color _mutedText = Color(0xFF5A5878);
const Color _glass = Color(0x33FFFFFF);       // white at 20% — for icon circles

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  int todaySeconds = 0;
  int limitSeconds = 2700;
  Timer? _homeTimer;

  // stores the parent name loaded from secure storage
  String _parentName = 'Parent';

  // stores the real parent ID loaded from secure storage
  int _parentId = 0;

  @override
  void initState() {
    super.initState();
    loadScreenTime();
    _loadParentName();
    _loadParentId();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensurePin());
    _homeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      loadScreenTime();
    });
  }

  @override
  void dispose() {
    _homeTimer?.cancel();
    super.dispose();
  }

  // reads parent name saved during register/login
  Future<void> _loadParentName() async {
    final name = await ApiService.getParentName();
    if (!mounted) return;
    setState(() {
      _parentName = name;
    });
  }

  // reads real parentId saved during register/login
  Future<void> _loadParentId() async {
    final id = await ApiService.getParentId();
    print('✅ Loaded parentId: $id');
    if (!mounted) return;
    setState(() {
      _parentId = id;
    });
  }

  // A parent without a PIN creates one before the child gets the phone
  Future<void> _ensurePin() async {
    if (await ParentPin.exists() || !mounted) return;
    await requireParentPin(context);
  }

  Future<void> _openParentDashboard() async {
    if (!await requireParentPin(context) || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ParentDashboardScreen(parentId: _parentId),
      ),
    );
    loadScreenTime();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return 'Good morning 👋';
    if (hour >= 12 && hour < 17) return 'Good afternoon 👋';
    if (hour >= 17 && hour < 21) return 'Good evening 👋';
    return 'Good night 👋';
  }

  Future<void> loadScreenTime() async {
    final used = await ScreenTimeService.getTodaySeconds();
    final limit = await ScreenTimeService.getLimit();
    print('Screen time: $used seconds / $limit seconds');
    if (!mounted) return;
    setState(() {
      todaySeconds = used;
      limitSeconds = limit;
    });
  }

  Future<void> checkAndNavigate(Widget screen) async {
    final locked = await ScreenTimeService.isLimitReached();
    if (!mounted) return;
    if (locked) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LockedScreen()),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen),
      );
    }
    loadScreenTime();
  }

  String get screenTimeText {
    final usedMin = todaySeconds ~/ 60;
    final limitMin = limitSeconds ~/ 60;
    return '$usedMin / $limitMin min';
  }

  double get screenTimeProgress {
    if (limitSeconds == 0) return 0;
    return (todaySeconds / limitSeconds).clamp(0.0, 1.0);
  }

  // never shows a negative number if the limit is passed
  int get minutesLeft => math.max(0, (limitSeconds - todaySeconds) ~/ 60);

  // ─────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // white status bar icons on the purple header
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        // scrollable, so small phones never get a "bottom overflowed" error
        body: SingleChildScrollView(
          child: Column(
            children: [

              _buildHeaderWithScreenTime(),

              // space for the part of the screen-time card that hangs below the header
              const SizedBox(height: 82),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'What shall we watch?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF26215C),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    _buildOnlineCard(),

                    const SizedBox(height: 12),

                    // Offline + School side by side, same height
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildSmallCard(
                              color: _offlineGreen,
                              icon: Icons.file_download_outlined,
                              title: 'Offline Videos',
                              subtitle: 'Saved on this phone, no internet needed',
                              onTap: () => checkAndNavigate(const OfflineVideosScreen()),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildSmallCard(
                              color: _schoolBlue,
                              icon: Icons.school_rounded,
                              title: 'School Videos',
                              subtitle: 'Lessons from your teacher, by class',
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (context) => const SchoolVideosScreen()),
                              ).then((_) => loadScreenTime()),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    _buildParentButton(),

                    SizedBox(height: MediaQuery.of(context).padding.bottom + 28),
                  ],
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // PURPLE HEADER + SCREEN TIME CARD
  // ─────────────────────────────────────────
  Widget _buildHeaderWithScreenTime() {
    final topPad = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      children: [

        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(24, topPad + 20, 24, 84),
          decoration: const BoxDecoration(
            color: _brandPurple,
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getGreeting(),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD9D6F5),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Hi $_parentName!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  color: _brandRed,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text('🦁', style: TextStyle(fontSize: 26)),
                ),
              ),
            ],
          ),
        ),

        // screen time card overlaps the bottom of the header
        Positioned(
          left: 20,
          right: 20,
          bottom: -56,
          child: _buildScreenTimeCard(),
        ),

      ],
    );
  }

  Widget _buildScreenTimeCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Color(0x243C3489),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Screen time today',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _mutedText,
                ),
              ),
              Text(
                screenTimeText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _brandPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: screenTimeProgress,
              minHeight: 12,
              backgroundColor: const Color(0xFFE6F3F7).withOpacity(0) == Colors.transparent
                  ? const Color(0xFFE6E3F7)
                  : const Color(0xFFE6E3F7),
              // turns red when more than 80% of the time is used
              valueColor: AlwaysStoppedAnimation<Color>(
                screenTimeProgress > 0.8 ? _brandRed : _brandPurple,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$minutesLeft ${minutesLeft == 1 ? 'minute' : 'minutes'} left to play and learn',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────
  // ONLINE (big hero card)
  // ─────────────────────────────────────────
  Widget _buildOnlineCard() {
    return Material(
      color: _onlineRed,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: () => checkAndNavigate(const OnlineVideosScreen()),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Online Videos',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Fun videos and Shorts picked for kids',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Watch now',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: _onlineRed,
                            ),
                          ),
                          SizedBox(width: 2),
                          Icon(Icons.chevron_right_rounded, size: 18, color: _onlineRed),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: _glass,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.play_arrow_rounded, size: 48, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // SMALL CARD (used for Offline and School)
  // ─────────────────────────────────────────
  Widget _buildSmallCard({
    required Color color,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(26),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 196),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: _glass,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 28, color: Colors.white),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────
  // PARENT DASHBOARD BUTTON
  // ─────────────────────────────────────────
  Widget _buildParentButton() {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: _brandPurple, width: 2),
    );

    return Material(
      color: Colors.white,
      shape: shape,
      child: InkWell(
        customBorder: shape,
        onTap: _openParentDashboard,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_rounded, size: 22, color: _brandPurple),
              SizedBox(width: 10),
              Text(
                'Parent Dashboard',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: _brandPurple,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}