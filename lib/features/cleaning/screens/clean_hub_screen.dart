import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/gallery_stats_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';

class CleanHubScreen extends ConsumerWidget {
  const CleanHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(galleryStatsProvider);
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;

    final categories = [
      (
        'Quick Clean',
        'All accessible media',
        Icons.bolt_rounded,
        AppColors.primaryViolet,
        stats.totalAccessibleMedia > 0
            ? '${stats.totalAccessibleMedia} items'
            : null,
        '${AppRoutes.swipe}?mode=quick',
      ),
      (
        'Photos',
        'Swipe & filter images',
        Icons.photo_outlined,
        AppColors.secondaryPurple,
        stats.photoCount > 0 ? '${stats.photoCount} items' : null,
        '${AppRoutes.category}?mode=photos',
      ),
      (
        'Videos',
        'Review clips & duration',
        Icons.videocam_outlined,
        AppColors.pinkAccent,
        stats.videoCount > 0 ? '${stats.videoCount} items' : null,
        '${AppRoutes.category}?mode=videos',
      ),
      (
        'Screenshots',
        'Review screenshots',
        Icons.screenshot_outlined,
        AppColors.info,
        stats.screenshotCount > 0 ? '${stats.screenshotCount} items' : null,
        '${AppRoutes.category}?mode=screenshots',
      ),
      (
        'Duplicates',
        'Analysis required',
        Icons.copy_all_rounded,
        AppColors.warning,
        null,
        AppRoutes.duplicates,
      ),
      (
        'Similar Media',
        'Analysis required',
        Icons.layers_outlined,
        AppColors.secondaryPurple,
        null,
        AppRoutes.similar,
      ),
      (
        'Large Files',
        'Storage-heavy media',
        Icons.sd_storage_outlined,
        AppColors.delete,
        null,
        '${AppRoutes.category}?mode=large',
      ),
      (
        'Old Media',
        'Older photos & videos',
        Icons.calendar_today_outlined,
        AppColors.success,
        null,
        '${AppRoutes.category}?mode=old',
      ),
      (
        'Downloads',
        'Downloaded media',
        Icons.download_outlined,
        AppColors.info,
        null,
        '${AppRoutes.category}?mode=downloads',
      ),
      (
        'Albums',
        'Clean by album',
        Icons.folder_outlined,
        AppColors.secondaryPurple,
        stats.albumCount > 0 ? '${stats.albumCount} albums' : null,
        AppRoutes.albums,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Clean Your Gallery', style: TextStyle(fontSize: 20)),
            Text(
              'Choose what you want to review.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined),
            tooltip: 'Deletion Queue',
            onPressed: () => context.push(AppRoutes.deletionQueue),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryViolet.withValues(alpha: 0.32),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Quick Clean', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'Review your photos and videos with a simple swipe.',
                    style: TextStyle(
                      color: AppColors.textPrimary.withValues(alpha: 0.9),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    statsAsync.isLoading
                        ? 'Scanning accessible media…'
                        : '${stats.totalAccessibleMedia} total • ${stats.photoCount} photos • ${stats.videoCount} videos',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () =>
                          context.push('${AppRoutes.swipe}?mode=quick'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            AppColors.background.withValues(alpha: 0.85),
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                        ),
                      ),
                      child: const Text(
                        'Start Quick Clean',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.md,
                mainAxisSpacing: AppSpacing.md,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final (title, subtitle, icon, color, countLabel, route) =
                    categories[index];
                return SwipeCleanCard(
                  onTap: () => context.push(route),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconContainer(icon: icon, color: color, size: 38),
                          if (countLabel != null)
                            Flexible(
                              child: Text(
                                countLabel,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
