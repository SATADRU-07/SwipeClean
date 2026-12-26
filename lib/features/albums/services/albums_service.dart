import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../core/permissions/media_permission_service.dart';
import '../../../core/services/preferences_service.dart';

enum AlbumSortOption {
  mostItems('Most items'),
  fewestItems('Fewest items'),
  nameAZ('Name A–Z'),
  nameZA('Name Z–A');

  const AlbumSortOption(this.label);
  final String label;
}

class DeviceAlbumInfo {
  const DeviceAlbumInfo({
    required this.id,
    required this.name,
    required this.assetCount,
    required this.path,
    required this.isExcluded,
    this.coverAsset,
  });

  final String id;
  final String name;
  final int assetCount;
  final AssetPathEntity path;
  final bool isExcluded;
  final AssetEntity? coverAsset;
}

final excludedAlbumIdsProvider = StateProvider<Set<String>>((ref) {
  return ref.watch(preferencesServiceProvider).excludedAlbumIds;
});

final albumSortOptionProvider = StateProvider<AlbumSortOption>((ref) {
  return AlbumSortOption.mostItems;
});

final deviceAlbumsProvider = FutureProvider<List<DeviceAlbumInfo>>((ref) async {
  final access = ref.watch(mediaAccessStatusProvider);
  if (!access.hasAnyAccess) return const [];

  final excludedIds = ref.watch(excludedAlbumIdsProvider);
  final sortOption = ref.watch(albumSortOptionProvider);
  final paths = await PhotoManager.getAssetPathList(
    type: RequestType.common,
    hasAll: false,
  );

  final albums = <DeviceAlbumInfo>[];
  for (final path in paths) {
    final count = await path.assetCountAsync;
    if (count == 0) continue;
    final first = await path.getAssetListRange(start: 0, end: 1);
    albums.add(
      DeviceAlbumInfo(
        id: path.id,
        name: path.name,
        assetCount: count,
        path: path,
        isExcluded: excludedIds.contains(path.id),
        coverAsset: first.isNotEmpty ? first.first : null,
      ),
    );
  }

  switch (sortOption) {
    case AlbumSortOption.mostItems:
      albums.sort((a, b) => b.assetCount.compareTo(a.assetCount));
    case AlbumSortOption.fewestItems:
      albums.sort((a, b) => a.assetCount.compareTo(b.assetCount));
    case AlbumSortOption.nameAZ:
      albums.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    case AlbumSortOption.nameZA:
      albums.sort(
          (a, b) => b.name.toLowerCase().compareTo(a.name.toLowerCase()));
  }
  return albums;
});
