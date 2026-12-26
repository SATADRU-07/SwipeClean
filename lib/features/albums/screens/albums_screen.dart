import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../services/albums_service.dart';

class AlbumsScreen extends ConsumerWidget {
  const AlbumsScreen({super.key});

  Future<void> _toggleExclude(WidgetRef ref, DeviceAlbumInfo album) async {
    final current = Set<String>.from(ref.read(excludedAlbumIdsProvider));
    if (current.contains(album.id)) {
      current.remove(album.id);
    } else {
      current.add(album.id);
    }
    await ref.read(preferencesServiceProvider).setExcludedAlbumIds(current);
    ref.read(excludedAlbumIdsProvider.notifier).state = current;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albumsAsync = ref.watch(deviceAlbumsProvider);
    final sortOption = ref.watch(albumSortOptionProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Albums', style: TextStyle(fontSize: 19)),
            Text(
              'Sorted by: ${sortOption.label}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          PopupMenuButton<AlbumSortOption>(
            tooltip: 'Sort Albums',
            icon: const Icon(Icons.sort_rounded),
            initialValue: sortOption,
            onSelected: (option) =>
                ref.read(albumSortOptionProvider.notifier).state = option,
            itemBuilder: (context) => AlbumSortOption.values
                .map(
                  (o) => PopupMenuItem<AlbumSortOption>(
                    value: o,
                    child: Text(o.label),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: albumsAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryViolet),
          ),
          error: (_, __) => const Center(child: Text('Unable to load albums.')),
          data: (albums) {
            if (albums.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Center(
                  child: SwipeCleanCard(
                    child: Text(
                      'No accessible albums found. Grant media permission to browse your albums.',
                      style: Theme.of(context).textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: albums.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final album = albums[index];
                return SwipeCleanCard(
                  onTap: () => context.push(
                    '${AppRoutes.swipe}?mode=album'
                    '&albumId=${Uri.encodeComponent(album.id)}'
                    '&albumName=${Uri.encodeComponent(album.name)}',
                  ),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: SizedBox(
                          width: 60,
                          height: 60,
                          child: album.coverAsset != null
                              ? FutureBuilder<Uint8List?>(
                                  future: album.coverAsset!
                                      .thumbnailDataWithSize(
                                    const ThumbnailSize(200, 200),
                                  ),
                                  builder: (context, snapshot) {
                                    final bytes = snapshot.data;
                                    if (bytes == null) {
                                      return Container(
                                          color: AppColors.cardElevated);
                                    }
                                    return Image.memory(bytes,
                                        fit: BoxFit.cover);
                                  },
                                )
                              : Container(
                                  color: AppColors.cardElevated,
                                  child: const Icon(
                                    Icons.folder_outlined,
                                    color: AppColors.secondaryPurple,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              album.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${album.assetCount} item${album.assetCount == 1 ? '' : 's'}'
                              '${album.isExcluded ? ' • Excluded from Quick Clean' : ''}',
                              style: TextStyle(
                                color: album.isExcluded
                                    ? AppColors.warning
                                    : AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: album.isExcluded
                            ? 'Restore to Quick Clean'
                            : 'Exclude from Quick Clean',
                        icon: Icon(
                          album.isExcluded
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: album.isExcluded
                              ? AppColors.warning
                              : AppColors.textSecondary,
                        ),
                        onPressed: () => _toggleExclude(ref, album),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
