import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/services/gallery_stats_service.dart';
import '../../../core/services/media_delete_service.dart';
import '../../../core/services/storage_info_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../../../data/database/app_database.dart';

class DeletionQueueScreen extends ConsumerStatefulWidget {
  const DeletionQueueScreen({super.key});

  @override
  ConsumerState<DeletionQueueScreen> createState() =>
      _DeletionQueueScreenState();
}

class _DeletionQueueScreenState extends ConsumerState<DeletionQueueScreen> {
  bool _processing = false;

  Future<void> _confirmAndRunDeletion(
    List<MediaReviewRecord> items, {
    required bool trashOnly,
  }) async {
    final totalBytes = items.fold<int>(0, (sum, i) => sum + i.sizeBytes);
    final photosCount = items.where((i) => !i.isVideo).length;
    final videosCount = items.where((i) => i.isVideo).length;

    final proceed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondaryBackground,
        title: Text(
          trashOnly ? 'Move Selected Media to Trash?' : 'Final Deletion Review',
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        content: Text(
          'Selected: ${items.length} item(s) ($photosCount photos, $videosCount videos)\n'
          'Potential space to reclaim: ${ByteFormatter.format(totalBytes)}\n\n'
          'Files selected for deletion will be removed from your accessible gallery. '
          'If your photos or videos are synchronised with a cloud service, deletion may also affect other synced devices.\n\n'
          'Android will display a system approval dialog. You can cancel before approving.',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  trashOnly ? AppColors.warning : AppColors.delete,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (proceed != true || !mounted) return;

    setState(() => _processing = true);
    final service = ref.read(mediaDeleteServiceProvider);
    final response = trashOnly
        ? await service.requestTrash(items)
        : await service.requestDelete(items);

    if (!mounted) return;
    setState(() => _processing = false);

    switch (response.result) {
      case MediaDeleteResult.approved:
        final deletedSet = response.deletedIds.toSet();
        final deletedItems = items
            .where((i) => deletedSet.contains(i.mediaId))
            .toList();
        final effectiveItems = deletedItems.isNotEmpty ? deletedItems : items;
        final delPhotos = effectiveItems.where((i) => !i.isVideo).length;
        final delVideos = effectiveItems.where((i) => i.isVideo).length;
        final delBytes =
            effectiveItems.fold<int>(0, (sum, i) => sum + i.sizeBytes);

        final db = await ref.read(appDatabaseProvider).database;
        await db.insert('cleaning_history', {
          'session_name': trashOnly ? 'Moved to Trash' : 'User-Approved Deletion',
          'timestamp_ms': DateTime.now().millisecondsSinceEpoch,
          'photos_reviewed': delPhotos,
          'videos_reviewed': delVideos,
          'items_kept': 0,
          'items_queued': effectiveItems.length,
          'bytes_recovered': delBytes,
        });
        for (final item in effectiveItems) {
          await ref.read(appDatabaseProvider).deleteReview(item.mediaId);
        }
        ref.invalidate(deletionQueueProvider);
        ref.invalidate(galleryStatsProvider);
        ref.invalidate(deviceStorageInfoProvider);
        ref.invalidate(recentActivityProvider);
        ref.invalidate(allHistoryProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                trashOnly
                    ? 'Moved ${effectiveItems.length} item(s) to Trash.'
                    : 'Deleted ${effectiveItems.length} item(s) (${ByteFormatter.format(delBytes)}).',
              ),
            ),
          );
        }
      case MediaDeleteResult.cancelled:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Deletion cancelled. All items remain in your queue.'),
          ),
        );
      case MediaDeleteResult.unsupported:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Android 11 (API 30) or higher is required for system consent deletion.',
            ),
          ),
        );
      case MediaDeleteResult.empty:
      case MediaDeleteResult.error:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to complete the deletion request. Your queue was preserved.',
            ),
          ),
        );
    }
  }

  Future<void> _clearQueue(List<MediaReviewRecord> items) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondaryBackground,
        title: const Text('Clear Deletion Queue?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'This removes all items from the queue without deleting any original files.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.primaryViolet),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear Queue'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    for (final item in items) {
      await ref.read(appDatabaseProvider).deleteReview(item.mediaId);
    }
    ref.invalidate(deletionQueueProvider);
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(deletionQueueProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.pop(),
        ),
        title: const Text('Deletion Queue'),
        actions: [
          if (queueAsync.valueOrNull?.isNotEmpty == true)
            TextButton(
              onPressed: _processing
                  ? null
                  : () => _clearQueue(queueAsync.valueOrNull!),
              child: const Text('Clear',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: queueAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryViolet),
          ),
          error: (_, __) => const Center(
            child: Text('Unable to load deletion queue.'),
          ),
          data: (items) {
            if (items.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Center(
                  child: SwipeCleanCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const IconContainer(
                          icon: Icons.delete_sweep_outlined,
                          color: AppColors.primaryViolet,
                          size: 64,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Deletion Queue is Empty',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Items you swipe left to delete appear here safely. Original files are never deleted automatically.',
                          style: Theme.of(context).textTheme.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final totalBytes =
                items.fold<int>(0, (sum, item) => sum + item.sizeBytes);
            final photosCount = items.where((i) => !i.isVideo).length;
            final videosCount = items.where((i) => i.isVideo).length;

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: SwipeCleanCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${items.length} queued ($photosCount photos, $videosCount videos)',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              'Potential space to reclaim: ${ByteFormatter.format(totalBytes)}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const Text(
                          'Not deleted',
                          style: TextStyle(
                            color: AppColors.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      return SwipeCleanCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            IconContainer(
                              icon: item.isVideo
                                  ? Icons.videocam_outlined
                                  : Icons.photo_outlined,
                              color: item.isVideo
                                  ? AppColors.pinkAccent
                                  : AppColors.primaryViolet,
                              size: 40,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.isVideo ? 'Video' : 'Photo',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  Text(
                                    item.sizeBytes > 0
                                        ? ByteFormatter.format(item.sizeBytes)
                                        : 'Size unavailable',
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: _processing
                                  ? null
                                  : () async {
                                      await ref
                                          .read(appDatabaseProvider)
                                          .deleteReview(item.mediaId);
                                      ref.invalidate(deletionQueueProvider);
                                    },
                              child: const Text(
                                'Restore',
                                style: TextStyle(color: AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      children: [
                        GradientButton(
                          label: _processing
                              ? 'Requesting Approval…'
                              : 'Review & Delete (${items.length})',
                          subtitle: ByteFormatter.format(totalBytes),
                          onPressed: _processing
                              ? null
                              : () => _confirmAndRunDeletion(
                                    items,
                                    trashOnly: false,
                                  ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        TextButton(
                          onPressed: _processing
                              ? null
                              : () => _confirmAndRunDeletion(
                                    items,
                                    trashOnly: true,
                                  ),
                          child: const Text(
                            'Move to Trash Instead (Android 11+)',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
