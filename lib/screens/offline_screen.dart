
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../database_helper.dart';
import '../screen_time_service.dart';
import 'video_player_screen.dart';
import 'dart:async';

class OfflineVideosScreen extends StatefulWidget {
  const OfflineVideosScreen({super.key});

  @override
  State<OfflineVideosScreen> createState() => _OfflineVideosScreenState();
}

class _OfflineVideosScreenState extends State<OfflineVideosScreen> {

  List<Map<String, dynamic>> videos = [];
  String selectedCategory = 'All';

  // ✅ NEW — screen time timer
  Timer? _timer;

  final List<String> categories = [
    'All', 'Education', 'Creativity', 'Nature', 'Stories', 'Music'
  ];

  final Map<String, Color> categoryColors = {
    'All':        const Color(0xFFE24B4A),
    'Education':  const Color(0xFF185FA5),
    'Creativity': const Color(0xFF993556),
    'Nature':     const Color(0xFF3B6D11),
    'Stories':    const Color(0xFF854F0B),
    'Music':      const Color(0xFF993C1D),
  };

  final Map<String, Color> categoryBgColors = {
    'All':        const Color(0xFFFFEBEB),
    'Education':  const Color(0xFFE6F1FB),
    'Creativity': const Color(0xFFF9E8EF),
    'Nature':     const Color(0xFFEAF3DE),
    'Stories':    const Color(0xFFFAEEDA),
    'Music':      const Color(0xFFFAECE7),
  };

  final Map<String, String> categoryIcons = {
    'All':        '🎬',
    'Education':  '📚',
    'Creativity': '🎨',
    'Nature':     '🌿',
    'Stories':    '📖',
    'Music':      '🎵',
  };

  @override
  void initState() {
    super.initState();
    loadVideos();
    _startTimer(); // ✅ NEW — start tracking screen time
  }

  // ✅ NEW — same pattern as online_screen.dart
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      await ScreenTimeService.addSeconds(1);
      print('Offline screen time: +1 second');
    });
  }

  @override
  void dispose() {
    _timer?.cancel(); // ✅ NEW — stop timer when leaving screen
    super.dispose();
  }

  Future<void> loadVideos() async {
    final data = await DatabaseHelper.instance.getAllVideos();
    setState(() => videos = data);
  }

  Future<void> pickVideo() async {
    String? selectedCat = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Select Category',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3C3489),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: ['Education', 'Creativity', 'Nature', 'Stories', 'Music']
              .map((cat) {
            final color = categoryColors[cat] ?? const Color(0xFFE24B4A);
            final bg = categoryBgColors[cat] ?? const Color(0xFFFFEBEB);
            final icon = categoryIcons[cat] ?? '🎬';
            return GestureDetector(
              onTap: () => Navigator.pop(context, cat),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    Text(icon, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Text(
                      cat,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: color,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: color, size: 18),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );

    if (selectedCat == null) return;

    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.video,
    );

    if (result != null) {
      final file = result.files.single;
      await DatabaseHelper.instance.insertVideo({
        'title': file.name.replaceAll(RegExp(r'\.[^.]+$'), ''),
        'file_path': file.path!,
        'category': selectedCat,
        'created_at': DateTime.now().toIso8601String(),
      });
      loadVideos();
    }
  }

  Future<void> deleteVideo(int id) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Video', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF3C3489))),
        content: const Text('Are you sure you want to delete this video?', style: TextStyle(fontSize: 13, color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE24B4A),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await DatabaseHelper.instance.deleteVideo(id);
      loadVideos();
    }
  }

  List<Map<String, dynamic>> get filteredVideos {
    if (selectedCategory == 'All') return videos;
    return videos.where((v) => v['category'] == selectedCategory).toList();
  }

  int countByCategory(String cat) {
    if (cat == 'All') return videos.length;
    return videos.where((v) => v['category'] == cat).length;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF3C3489),
      body: SafeArea(
        child: Column(
          children: [

            // ── HEADER ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                children: [

                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFF26215C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.arrow_back,
                              color: Colors.white70, size: 18),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Offline Videos',
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
                          Text('Parent uploaded content',
                              style: TextStyle(
                                  fontSize: 10, color: Color(0xFFAFA9EC))),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: pickVideo,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE24B4A),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.add, color: Colors.white, size: 16),
                              SizedBox(width: 4),
                              Text('Add Video',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Stats row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF26215C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${videos.length}',
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                              const Text('Total',
                                  style: TextStyle(
                                      fontSize: 9, color: Color(0xFFAFA9EC))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF26215C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${countByCategory('Education')}',
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF85B7EB)),
                              ),
                              const Text('Education',
                                  style: TextStyle(
                                      fontSize: 9, color: Color(0xFFAFA9EC))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF26215C),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                '${countByCategory('Nature')}',
                                style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF9FE1CB)),
                              ),
                              const Text('Nature',
                                  style: TextStyle(
                                      fontSize: 9, color: Color(0xFFAFA9EC))),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── WHITE SECTION ──
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFF8F7FF),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  children: [

                    // Category pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Row(
                        children: categories.map((category) {
                          bool isSelected = selectedCategory == category;
                          final color = categoryColors[category] ?? const Color(0xFFE24B4A);
                          final icon = categoryIcons[category] ?? '🎬';
                          return GestureDetector(
                            onTap: () =>
                                setState(() => selectedCategory = category),
                            child: Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFE24B4A)
                                    : const Color(0xFFEEEDFE),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$icon $category',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.w500
                                      : FontWeight.normal,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF3C3489),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Video list or empty state
                    Expanded(
                      child: filteredVideos.isEmpty
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('📂', style: TextStyle(fontSize: 60)),
                          const SizedBox(height: 16),
                          const Text(
                            'No videos yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF3C3489),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tap Add Video to upload\nyour first video for your child',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 24),
                          GestureDetector(
                            onTap: pickVideo,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 24, vertical: 12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFE24B4A),
                                    Color(0xFF3C3489),
                                  ],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.add,
                                      color: Colors.white, size: 18),
                                  SizedBox(width: 8),
                                  Text(
                                    'Add First Video',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                          : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredVideos.length,
                        itemBuilder: (context, index) {
                          final video = filteredVideos[index];
                          final color = categoryColors[video['category']] ??
                              const Color(0xFFE24B4A);
                          final bg = categoryBgColors[video['category']] ??
                              const Color(0xFFFFEBEB);
                          final icon =
                              categoryIcons[video['category']] ?? '🎬';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                  color: const Color(0xFFEEEDFE), width: 0.5),
                            ),
                            child: Row(
                              children: [

                                // Icon
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(icon,
                                        style:
                                        const TextStyle(fontSize: 24)),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                // Title and category
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        video['title'],
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF26215C),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2),
                                            decoration: BoxDecoration(
                                              color: bg,
                                              borderRadius:
                                              BorderRadius.circular(
                                                  20),
                                            ),
                                            child: Text(
                                              video['category'],
                                              style: TextStyle(
                                                  fontSize: 9,
                                                  color: color,
                                                  fontWeight:
                                                  FontWeight.w500),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text('Offline',
                                              style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // ✅ Play button — timer pauses while video plays
                                GestureDetector(
                                  onTap: () async {
                                    _timer?.cancel(); // ✅ pause timer while video plays
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            VideoPlayerScreen(
                                              videoPath: video['file_path'],
                                              videoTitle: video['title'],
                                              isOnline: false,
                                            ),
                                      ),
                                    );
                                    _startTimer(); // ✅ resume timer when back
                                  },
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEEEDFE),
                                      borderRadius:
                                      BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.play_arrow,
                                        color: Color(0xFFE24B4A),
                                        size: 18),
                                  ),
                                ),

                                const SizedBox(width: 6),

                                // Delete button
                                GestureDetector(
                                  onTap: () =>
                                      deleteVideo(video['id']),
                                  child: Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFEBEB),
                                      borderRadius:
                                      BorderRadius.circular(8),
                                    ),
                                    child: const Icon(Icons.delete_outline,
                                        color: Color(0xFFE24B4A),
                                        size: 18),
                                  ),
                                ),

                              ],
                            ),
                          );
                        },
                      ),
                    ),

                  ],
                ),
              ),
            ),

          ],
        ),
      ),
    );
  }
}