import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/permissions/media_permission_service.dart';
import '../../../data/database/app_database.dart';
import '../models/swipe_models.dart';

class SwipeRequest {
  const SwipeRequest({
    required this.mode,
    this.albumId,
    this.dateFilter = 'all',
    this.sortOption = 'newest',
  });

  final String mode;
  final String? albumId;
  final String dateFilter;
  final String sortOption;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SwipeRequest &&
          mode == other.mode &&
          albumId == other.albumId &&
          dateFilter == other.dateFilter &&
          sortOption == other.sortOption;

  @override
  int get hashCode => Object.hash(mode, albumId, dateFilter, sortOption);
}

class SwipeController extends StateNotifier<SwipeSessionState> {
  SwipeController(this._ref, this._request)
      : super(SwipeSessionState(mode: _request.mode)) {
    loadSession();
  }

  final Ref _ref;
  final SwipeRequest _request;

  static const int _largeFileThresholdBytes = 10 * 1024 * 1024; // 10 MB
  static const int _oldMediaDays = 180;

  bool _isScreenshot(AssetEntity asset, {String? albumName}) {
    final title = (asset.title ?? '').toLowerCase();
    final rel = (asset.relativePath ?? '').toLowerCase();
    final alb = (albumName ?? '').toLowerCase();
    return title.contains('screenshot') ||
        rel.contains('screenshot') ||
        alb.contains('screenshot');
  }

  bool _isDownload(AssetEntity asset, {String? albumName}) {
    final rel = (asset.relativePath ?? '').toLowerCase();
    final alb = (albumName ?? '').toLowerCase();
    return rel.contains('download') || alb.contains('download');
  }

  Future<void> loadSession({bool includeReviewed = false}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final permissionService = _ref.read(mediaPermissionServiceProvider);
      final status = await permissionService.checkPermissionStatus();
      _ref.read(mediaAccessStatusProvider.notifier).state = status;

      if (!status.hasAnyAccess) {
        state = state.copyWith(
          isLoading: false,
          permissionDenied: true,
          isLimitedAccess: false,
          items: const [],
        );
        return;
      }

      final db = _ref.read(appDatabaseProvider);
      final reviews = await db.getAllReviews();

      final requestType = switch (_request.mode) {
        'photos' || 'screenshots' => RequestType.image,
        'videos' => RequestType.video,
        _ => RequestType.common,
      };

      final paths = await PhotoManager.getAssetPathList(
        type: requestType,
        hasAll: true,
      );

      final collected = <AssetEntity>[];
      if (_request.albumId != null && _request.albumId!.isNotEmpty) {
        final target = paths.where((p) => p.id == _request.albumId).toList();
        if (target.isNotEmpty) {
          final count = await target.first.assetCountAsync;
          if (count > 0) {
            collected.addAll(
              await target.first.getAssetListRange(start: 0, end: count),
            );
          }
        }
      } else if (_request.mode == 'screenshots' || _request.mode == 'downloads') {
        for (final path in paths) {
          final count = await path.assetCountAsync;
          if (count == 0) continue;
          final list = await path.getAssetListRange(start: 0, end: count);
          for (final asset in list) {
            final match = _request.mode == 'screenshots'
                ? _isScreenshot(asset, albumName: path.name)
                : _isDownload(asset, albumName: path.name);
            if (match) collected.add(asset);
          }
        }
      } else if (paths.isNotEmpty) {
        final target = paths.firstWhere(
          (p) => p.isAll,
          orElse: () => paths.first,
        );
        final count = await target.assetCountAsync;
        if (count > 0) {
          collected.addAll(
            await target.getAssetListRange(start: 0, end: count),
          );
        }
      }

      // Deduplicate by asset id
      final seen = <String>{};
      var filtered = collected.where((e) => seen.add(e.id)).toList();

      // Mode-specific filtering
      if (_request.mode == 'old') {
        final cutoff =
            DateTime.now().subtract(const Duration(days: _oldMediaDays));
        filtered =
            filtered.where((e) => e.createDateTime.isBefore(cutoff)).toList();
      }

      // Date filter
      final now = DateTime.now();
      filtered = switch (_request.dateFilter) {
        'today' => filtered
            .where((e) => now.difference(e.createDateTime).inHours <= 24)
            .toList(),
        'last7Days' => filtered
            .where((e) => now.difference(e.createDateTime).inDays <= 7)
            .toList(),
        'last30Days' => filtered
            .where((e) => now.difference(e.createDateTime).inDays <= 30)
            .toList(),
        'olderThan6Months' => filtered
            .where((e) => now.difference(e.createDateTime).inDays >= 180)
            .toList(),
        'olderThan1Year' => filtered
            .where((e) => now.difference(e.createDateTime).inDays >= 365)
            .toList(),
        _ => filtered,
      };

      // Review filter
      if (!includeReviewed) {
        filtered = filtered.where((e) {
          final r = reviews[e.id];
          return r == null || r.status == MediaReviewStatus.unreviewed;
        }).toList();
      }

      // File-size lookup for large mode or size sorting
      final sizes = <String, int>{};
      if (_request.mode == 'large' ||
          _request.sortOption == 'largest' ||
          _request.sortOption == 'smallest') {
        for (final asset in filtered) {
          final cached = reviews[asset.id]?.sizeBytes ?? 0;
          if (cached > 0) {
            sizes[asset.id] = cached;
            continue;
          }
          try {
            final file = await asset.file;
            if (file != null) {
              sizes[asset.id] = await file.length();
            }
          } catch (_) {
            sizes[asset.id] = 0;
          }
        }
        if (_request.mode == 'large') {
          filtered = filtered
              .where((e) => (sizes[e.id] ?? 0) >= _largeFileThresholdBytes)
              .toList();
        }
      }

      // Apply sorting
      switch (_request.sortOption) {
        case 'oldest':
          filtered.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
        case 'largest':
          filtered.sort((a, b) => (sizes[b.id] ?? 0).compareTo(sizes[a.id] ?? 0));
        case 'smallest':
          filtered.sort((a, b) => (sizes[a.id] ?? 0).compareTo(sizes[b.id] ?? 0));
        case 'longestDuration':
          filtered.sort((a, b) => b.duration.compareTo(a.duration));
        case 'shortestDuration':
          filtered.sort((a, b) => a.duration.compareTo(b.duration));
        case 'newest':
        default:
          filtered.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
      }

      state = state.copyWith(
        isLoading: false,
        permissionDenied: false,
        isLimitedAccess: status == MediaAccessStatus.limited,
        items: filtered,
        currentIndex: 0,
        reviews: reviews,
        undoStack: const [],
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load gallery media. Please try again.',
      );
    }
  }

  Future<void> performAction(SwipeAction action) async {
    final asset = state.currentItem;
    if (asset == null) return;

    final prevRecord = state.reviews[asset.id];
    int sizeBytes = prevRecord?.sizeBytes ?? 0;
    if (sizeBytes == 0) {
      try {
        final file = await asset.file;
        if (file != null) {
          sizeBytes = await file.length();
        }
      } catch (_) {
        sizeBytes = 0;
      }
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final newStatus = switch (action) {
      SwipeAction.delete => MediaReviewStatus.queued,
      SwipeAction.keep => MediaReviewStatus.kept,
      SwipeAction.skip => MediaReviewStatus.skipped,
      SwipeAction.favourite =>
        prevRecord?.status ?? MediaReviewStatus.kept,
    };
    final newFavourite = action == SwipeAction.favourite
        ? true
        : (prevRecord?.isFavourite ?? false);

    final updatedRecord = MediaReviewRecord(
      mediaId: asset.id,
      status: newStatus,
      isFavourite: newFavourite,
      isVideo: asset.type == AssetType.video,
      sizeBytes: sizeBytes,
      updatedAtMs: nowMs,
    );

    final db = _ref.read(appDatabaseProvider);
    await db.upsertReview(updatedRecord);
    _ref.invalidate(deletionQueueProvider);

    final updatedReviews = Map<String, MediaReviewRecord>.from(state.reviews)
      ..[asset.id] = updatedRecord;
    final updatedUndo = [
      ...state.undoStack,
      SwipeHistoryEntry(
        index: state.currentIndex,
        mediaId: asset.id,
        action: action,
        previousRecord: prevRecord,
      ),
    ];

    state = state.copyWith(
      reviews: updatedReviews,
      undoStack: updatedUndo,
      currentIndex: state.currentIndex + 1,
    );
  }

  Future<void> undoLastAction() async {
    if (state.undoStack.isEmpty) return;

    final last = state.undoStack.last;
    final remainingStack = state.undoStack.sublist(0, state.undoStack.length - 1);
    final db = _ref.read(appDatabaseProvider);
    final updatedReviews = Map<String, MediaReviewRecord>.from(state.reviews);

    if (last.previousRecord == null) {
      await db.deleteReview(last.mediaId);
      updatedReviews.remove(last.mediaId);
    } else {
      await db.upsertReview(last.previousRecord!);
      updatedReviews[last.mediaId] = last.previousRecord!;
    }
    _ref.invalidate(deletionQueueProvider);

    state = state.copyWith(
      reviews: updatedReviews,
      undoStack: remainingStack,
      currentIndex: last.index,
    );
  }
}

final swipeControllerProvider = StateNotifierProvider.autoDispose
    .family<SwipeController, SwipeSessionState, SwipeRequest>(
  (ref, request) => SwipeController(ref, request),
);
