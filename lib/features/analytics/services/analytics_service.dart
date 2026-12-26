import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/database/app_database.dart';

class ActivityAnalytics {
  const ActivityAnalytics({
    required this.totalReviewed,
    required this.keptCount,
    required this.favouritedCount,
    required this.skippedCount,
    required this.queuedCount,
    required this.queuedEstimatedBytes,
    required this.confirmedDeletedItems,
    required this.confirmedDeletedBytes,
    required this.totalSessions,
  });

  final int totalReviewed;
  final int keptCount;
  final int favouritedCount;
  final int skippedCount;
  final int queuedCount;
  final int queuedEstimatedBytes;
  final int confirmedDeletedItems;
  final int confirmedDeletedBytes;
  final int totalSessions;
}

final activityAnalyticsProvider = FutureProvider<ActivityAnalytics>((ref) async {
  final db = ref.watch(appDatabaseProvider);
  final reviews = await db.getAllReviews();
  final history = await db.getHistory();

  int kept = 0;
  int fav = 0;
  int skipped = 0;
  int queued = 0;
  int queuedBytes = 0;

  for (final r in reviews.values) {
    if (r.isFavourite) fav++;
    switch (r.status) {
      case MediaReviewStatus.kept:
        kept++;
      case MediaReviewStatus.skipped:
        skipped++;
      case MediaReviewStatus.queued:
        queued++;
        queuedBytes += r.sizeBytes;
      case MediaReviewStatus.unreviewed:
        break;
    }
  }

  final confirmedItems = history.fold<int>(
    0,
    (sum, h) => sum + h.photosReviewed + h.videosReviewed,
  );
  final confirmedBytes = history.fold<int>(
    0,
    (sum, h) => sum + h.bytesRecovered,
  );

  return ActivityAnalytics(
    totalReviewed: kept + skipped + queued,
    keptCount: kept,
    favouritedCount: fav,
    skippedCount: skipped,
    queuedCount: queued,
    queuedEstimatedBytes: queuedBytes,
    confirmedDeletedItems: confirmedItems,
    confirmedDeletedBytes: confirmedBytes,
    totalSessions: history.length,
  );
});
