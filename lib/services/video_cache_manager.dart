import 'package:flutter_cache_manager/flutter_cache_manager.dart';

// A dedicated cache manager just for videos, separate from Flutter's default
// image cache. This controls how long videos stay cached and how many
// are kept before old ones get evicted.
class VideoCacheManager {
  static const key = 'kidLearnVideoCache';

  static CacheManager instance = CacheManager(
    Config(
      key,
      // Videos older than this are considered stale and re-downloaded
      stalePeriod: const Duration(days: 14),
      // Max number of cached video files before the oldest gets evicted
      // to make room for new ones — prevents unbounded device storage growth
      maxNrOfCacheObjects: 40,
    ),
  );
}