import 'package:flutter_test/flutter_test.dart';
import 'package:swipeclean/data/database/app_database.dart';
import 'package:swipeclean/features/swipe/models/swipe_models.dart';

void main() {
  group('MediaReviewRecord', () {
    test('toMap and fromMap preserve all fields', () {
      const record = MediaReviewRecord(
        mediaId: 'img_101',
        status: MediaReviewStatus.queued,
        isFavourite: true,
        isVideo: false,
        sizeBytes: 4096,
        updatedAtMs: 1700000000000,
      );

      final mapped = record.toMap();
      final restored = MediaReviewRecord.fromMap(mapped);

      expect(restored.mediaId, 'img_101');
      expect(restored.status, MediaReviewStatus.queued);
      expect(restored.isFavourite, isTrue);
      expect(restored.isVideo, isFalse);
      expect(restored.sizeBytes, 4096);
      expect(restored.updatedAtMs, 1700000000000);
    });
  });

  group('SwipeSessionState', () {
    test('reports correct empty defaults and queued bytes', () {
      const state = SwipeSessionState(
        isLoading: false,
        mode: 'photos',
        reviews: {
          'a': MediaReviewRecord(
            mediaId: 'a',
            status: MediaReviewStatus.queued,
            isFavourite: false,
            isVideo: false,
            sizeBytes: 2048,
            updatedAtMs: 1,
          ),
          'b': MediaReviewRecord(
            mediaId: 'b',
            status: MediaReviewStatus.kept,
            isFavourite: true,
            isVideo: false,
            sizeBytes: 1024,
            updatedAtMs: 2,
          ),
        },
      );

      expect(state.totalCount, 0);
      expect(state.remainingCount, 0);
      expect(state.canUndo, isFalse);
      expect(state.isComplete, isFalse);
      expect(state.queuedEstimatedBytes, 2048);
    });
  });
}
