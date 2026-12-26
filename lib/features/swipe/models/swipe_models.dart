import 'package:photo_manager/photo_manager.dart';

import '../../../data/database/app_database.dart';

enum SwipeAction {
  delete, // Queue for deletion (NEVER deletes immediately)
  keep,
  favourite,
  skip,
}

class SwipeHistoryEntry {
  const SwipeHistoryEntry({
    required this.index,
    required this.mediaId,
    required this.action,
    required this.previousRecord,
  });

  final int index;
  final String mediaId;
  final SwipeAction action;
  final MediaReviewRecord? previousRecord;
}

class SwipeSessionState {
  const SwipeSessionState({
    this.isLoading = true,
    this.errorMessage,
    this.permissionDenied = false,
    this.isLimitedAccess = false,
    this.mode = 'quick',
    this.items = const [],
    this.currentIndex = 0,
    this.reviews = const {},
    this.undoStack = const [],
  });

  final bool isLoading;
  final String? errorMessage;
  final bool permissionDenied;
  final bool isLimitedAccess;
  final String mode;
  final List<AssetEntity> items;
  final int currentIndex;
  final Map<String, MediaReviewRecord> reviews;
  final List<SwipeHistoryEntry> undoStack;

  bool get isComplete => !isLoading && items.isNotEmpty && currentIndex >= items.length;
  AssetEntity? get currentItem =>
      (currentIndex >= 0 && currentIndex < items.length) ? items[currentIndex] : null;
  AssetEntity? get nextItem =>
      (currentIndex + 1 >= 0 && currentIndex + 1 < items.length)
          ? items[currentIndex + 1]
          : null;

  int get totalCount => items.length;
  int get reviewedCount => currentIndex.clamp(0, items.length);
  int get remainingCount => (items.length - reviewedCount).clamp(0, items.length);
  bool get canUndo => undoStack.isNotEmpty;

  int get keptCount =>
      items.where((e) => reviews[e.id]?.status == MediaReviewStatus.kept).length;
  int get queuedCount =>
      items.where((e) => reviews[e.id]?.status == MediaReviewStatus.queued).length;
  int get skippedCount =>
      items.where((e) => reviews[e.id]?.status == MediaReviewStatus.skipped).length;
  int get favouriteCount =>
      items.where((e) => reviews[e.id]?.isFavourite == true).length;

  int get photosReviewed => items
      .take(reviewedCount)
      .where((e) => e.type == AssetType.image)
      .length;
  int get videosReviewed => items
      .take(reviewedCount)
      .where((e) => e.type == AssetType.video)
      .length;

  int get queuedEstimatedBytes => reviews.values
      .where((r) => r.status == MediaReviewStatus.queued)
      .fold<int>(0, (sum, r) => sum + r.sizeBytes);

  SwipeSessionState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool? permissionDenied,
    bool? isLimitedAccess,
    String? mode,
    List<AssetEntity>? items,
    int? currentIndex,
    Map<String, MediaReviewRecord>? reviews,
    List<SwipeHistoryEntry>? undoStack,
  }) {
    return SwipeSessionState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      permissionDenied: permissionDenied ?? this.permissionDenied,
      isLimitedAccess: isLimitedAccess ?? this.isLimitedAccess,
      mode: mode ?? this.mode,
      items: items ?? this.items,
      currentIndex: currentIndex ?? this.currentIndex,
      reviews: reviews ?? this.reviews,
      undoStack: undoStack ?? this.undoStack,
    );
  }
}
