import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../core/permissions/media_permission_service.dart';

enum GalleryScanStatus {
  notScanned,
  scanning,
  complete,
  limitedAccess,
  error,
}

class GalleryStats {
  const GalleryStats({
    required this.photoCount,
    required this.videoCount,
    required this.screenshotCount,
    required this.albumCount,
    required this.totalAccessibleMedia,
    required this.isLimitedAccess,
    required this.scanStatus,
    this.errorMessage,
  });

  final int photoCount;
  final int videoCount;
  final int screenshotCount;
  final int albumCount;
  final int totalAccessibleMedia;
  final bool isLimitedAccess;
  final GalleryScanStatus scanStatus;
  final String? errorMessage;

  static const GalleryStats empty = GalleryStats(
    photoCount: 0,
    videoCount: 0,
    screenshotCount: 0,
    albumCount: 0,
    totalAccessibleMedia: 0,
    isLimitedAccess: false,
    scanStatus: GalleryScanStatus.notScanned,
  );
}

class GalleryStatsService {
  Future<GalleryStats> loadStats(MediaAccessStatus accessStatus) async {
    if (!accessStatus.hasAnyAccess) {
      return GalleryStats.empty;
    }

    try {
      final imagePaths = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: true,
      );
      final videoPaths = await PhotoManager.getAssetPathList(
        type: RequestType.video,
        hasAll: true,
      );
      final allPaths = await PhotoManager.getAssetPathList(
        type: RequestType.common,
        hasAll: false,
      );

      int photoCount = 0;
      if (imagePaths.isNotEmpty) {
        final allPhotos = imagePaths.firstWhere(
          (p) => p.isAll,
          orElse: () => imagePaths.first,
        );
        photoCount = await allPhotos.assetCountAsync;
      }

      int videoCount = 0;
      if (videoPaths.isNotEmpty) {
        final allVideos = videoPaths.firstWhere(
          (p) => p.isAll,
          orElse: () => videoPaths.first,
        );
        videoCount = await allVideos.assetCountAsync;
      }

      int screenshotCount = 0;
      for (final path in imagePaths) {
        if (!path.isAll &&
            path.name.toLowerCase().contains('screenshot')) {
          screenshotCount += await path.assetCountAsync;
        }
      }

      final isLimited = accessStatus == MediaAccessStatus.limited;

      return GalleryStats(
        photoCount: photoCount,
        videoCount: videoCount,
        screenshotCount: screenshotCount,
        albumCount: allPaths.length,
        totalAccessibleMedia: photoCount + videoCount,
        isLimitedAccess: isLimited,
        scanStatus: isLimited
            ? GalleryScanStatus.limitedAccess
            : GalleryScanStatus.complete,
      );
    } catch (e) {
      return GalleryStats(
        photoCount: 0,
        videoCount: 0,
        screenshotCount: 0,
        albumCount: 0,
        totalAccessibleMedia: 0,
        isLimitedAccess: accessStatus == MediaAccessStatus.limited,
        scanStatus: GalleryScanStatus.error,
        errorMessage: e.toString(),
      );
    }
  }
}

final galleryStatsServiceProvider = Provider<GalleryStatsService>((ref) {
  return GalleryStatsService();
});

final galleryStatsProvider = FutureProvider<GalleryStats>((ref) async {
  final access = ref.watch(mediaAccessStatusProvider);
  return ref.watch(galleryStatsServiceProvider).loadStats(access);
});
