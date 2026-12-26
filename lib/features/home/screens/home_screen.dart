import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/services/gallery_stats_service.dart';
import '../../../core/services/storage_info_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../../../data/database/app_database.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAll();
    }
  }

  Future<void> _refreshAll() async {
    final status =
        await ref.read(mediaPermissionServiceProvider).checkPermissionStatus();
    if (!mounted) return;
    ref.read(mediaAccessStatusProvider.notifier).state = status;
    ref.invalidate(deviceStorageInfoProvider);
    ref.invalidate(galleryStatsProvider);
    ref.invalidate(recentActivityProvider);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning!';
    if (hour < 17) return 'Good afternoon!';
    return 'Good evening!';
  }

  @override
  Widget build(BuildContext context) {
    final permissionStatus = ref.watch(mediaAccessStatusProvider);
    final storageAsync = ref.watch(deviceStorageInfoProvider);
    final statsAsync = ref.watch(galleryStatsProvider);
    final activityAsync = ref.watch(recentActivityProvider);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.secondaryPurple,
            backgroundColor: AppColors.cardBackground,
            onRefresh: _refreshAll,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                _buildHeader(context, statsAsync),
                const SizedBox(height: AppSpacing.lg),
                if (permissionStatus == MediaAccessStatus.limited) ...[
                  _buildAccessBanner(
                    context,
                    title: 'Limited Media Access',
                    message:
                        'You granted access only to selected photos and videos. Expand access to review your entire gallery.',
                    color: AppColors.warning,
                    actionLabel: 'Expand Access',
                    onAction: () => ref
                        .read(mediaPermissionServiceProvider)
                        .openAppSettings(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ] else if (!permissionStatus.hasAnyAccess) ...[
                  _buildAccessBanner(
                    context,
                    title: 'Restricted Access',
                    message:
                        'Media permission is required to scan and clean your photos and videos.',
                    color: AppColors.delete,
                    actionLabel: 'Allow Media Access',
                    onAction: () => context.go(AppRoutes.permissions),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                _buildStorageCard(context, storageAsync, statsAsync),
                const SizedBox(height: AppSpacing.lg),
                _buildQuickCleanBanner(context),
                const SizedBox(height: AppSpacing.xl),
                _buildSmartSuggestions(context, statsAsync),
                const SizedBox(height: AppSpacing.xl),
                _buildCategoriesGrid(context, statsAsync),
                const SizedBox(height: AppSpacing.xl),
                _buildRecentActivity(context, activityAsync),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AsyncValue<GalleryStats> statsAsync,
  ) {
    final scanLabel = statsAsync.when(
      loading: () => 'Scanning…',
      error: (_, __) => 'Scan error',
      data: (stats) => switch (stats.scanStatus) {
        GalleryScanStatus.notScanned => 'Not scanned',
        GalleryScanStatus.scanning => 'Scanning…',
        GalleryScanStatus.complete => 'Scan complete',
        GalleryScanStatus.limitedAccess => 'Limited access',
        GalleryScanStatus.error => 'Scan error',
      },
    );

    final scanColor = statsAsync.when(
      loading: () => AppColors.secondaryPurple,
      error: (_, __) => AppColors.delete,
      data: (stats) => switch (stats.scanStatus) {
        GalleryScanStatus.complete => AppColors.success,
        GalleryScanStatus.limitedAccess => AppColors.warning,
        GalleryScanStatus.error => AppColors.delete,
        _ => AppColors.textSecondary,
      },
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.photo_library_rounded,
                size: 18,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                children: [
                  TextSpan(
                    text: 'Swipe',
                    style: TextStyle(color: AppColors.textPrimary),
                  ),
                  TextSpan(
                    text: 'Clean',
                    style: TextStyle(color: AppColors.secondaryPurple),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scanColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(color: scanColor.withValues(alpha: 0.4)),
              ),
              child: Text(
                scanLabel,
                style: TextStyle(
                  color: scanColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => context.go(AppRoutes.settings),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _greeting(),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Your gallery, under control.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  Widget _buildAccessBanner(
    BuildContext context, {
    required String title,
    required String message,
    required Color color,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return SwipeCleanCard(
      borderColor: color.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(message, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel,
              style: const TextStyle(color: AppColors.secondaryPurple),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorageCard(
    BuildContext context,
    AsyncValue<DeviceStorageInfo?> storageAsync,
    AsyncValue<GalleryStats> statsAsync,
  ) {
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;

    return SwipeCleanCard(
      onTap: () => context.go(AppRoutes.analytics),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your Storage', style: Theme.of(context).textTheme.titleLarge),
          Text(
            "Understand what's taking up space.",
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          storageAsync.when(
            loading: () => const SizedBox(
              height: 110,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primaryViolet),
              ),
            ),
            error: (_, __) => const Text(
              'Device storage information is unavailable.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            data: (info) {
              final usedLabel =
                  info != null ? ByteFormatter.format(info.usedBytes) : 'Unavailable';
              final totalLabel =
                  info != null ? ByteFormatter.format(info.totalBytes) : '—';
              final freeLabel =
                  info != null ? ByteFormatter.format(info.freeBytes) : '—';
              final percent = info?.usedPercent ?? 0;
              final ratio = info?.usedRatio ?? 0.0;

              return Row(
                children: [
                  StorageRingIndicator(
                    progress: ratio,
                    centerLabel: info != null ? '$percent%' : '—',
                    subLabel: info != null ? usedLabel : 'N/A',
                    size: 108,
                    strokeWidth: 10,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Device Storage',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '$usedLabel / $totalLabel',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          '$freeLabel available',
                          style: const TextStyle(
                            color: AppColors.success,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(color: AppColors.border, height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _BreakdownChip(
                  icon: Icons.photo_outlined,
                  label: 'Photos',
                  value: statsAsync.isLoading ? '…' : '${stats.photoCount}',
                  color: AppColors.secondaryPurple,
                  onTap: () => context.push('${AppRoutes.swipe}?mode=photos'),
                ),
              ),
              Expanded(
                child: _BreakdownChip(
                  icon: Icons.videocam_outlined,
                  label: 'Videos',
                  value: statsAsync.isLoading ? '…' : '${stats.videoCount}',
                  color: AppColors.pinkAccent,
                  onTap: () => context.push('${AppRoutes.swipe}?mode=videos'),
                ),
              ),
              Expanded(
                child: _BreakdownChip(
                  icon: Icons.screenshot_outlined,
                  label: 'Screenshots',
                  value:
                      statsAsync.isLoading ? '…' : '${stats.screenshotCount}',
                  color: AppColors.info,
                  onTap: () =>
                      context.push('${AppRoutes.swipe}?mode=screenshots'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickCleanBanner(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryViolet.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.bolt_rounded,
                color: AppColors.textPrimary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Ready to Clean?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Review your photos and videos with a simple swipe.',
            style: TextStyle(
              color: AppColors.textPrimary.withValues(alpha: 0.9),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.push('${AppRoutes.swipe}?mode=quick'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.background.withValues(alpha: 0.85),
                foregroundColor: AppColors.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text(
                'Start Quick Clean',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartSuggestions(
    BuildContext context,
    AsyncValue<GalleryStats> statsAsync,
  ) {
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;
    final suggestions = <Widget>[];

    if (stats.screenshotCount > 0) {
      suggestions.add(
        SwipeCleanCard(
          onTap: () => context.push('${AppRoutes.swipe}?mode=screenshots'),
          child: Row(
            children: [
              const IconContainer(
                icon: Icons.screenshot_rounded,
                color: AppColors.info,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stats.screenshotCount} Screenshots Found',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Review screenshots you may no longer need.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      );
    }

    if (stats.videoCount > 0) {
      suggestions.add(
        SwipeCleanCard(
          onTap: () => context.push('${AppRoutes.swipe}?mode=videos'),
          child: Row(
            children: [
              const IconContainer(
                icon: Icons.videocam_rounded,
                color: AppColors.pinkAccent,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stats.videoCount} Videos Accessible',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Your largest videos may be taking up significant storage.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Smart Suggestions', style: Theme.of(context).textTheme.titleLarge),
        Text(
          'Things worth reviewing in your gallery.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        if (suggestions.isEmpty)
          SwipeCleanCard(
            child: Text(
              'Your gallery is looking organised.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          )
        else
          ...suggestions.map(
            (w) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: w,
            ),
          ),
      ],
    );
  }

  Widget _buildCategoriesGrid(
    BuildContext context,
    AsyncValue<GalleryStats> statsAsync,
  ) {
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;
    final items = [
      _CategoryItem(
        title: 'Quick Clean',
        description: 'Photos & videos together',
        icon: Icons.bolt_rounded,
        color: AppColors.primaryViolet,
        count: stats.totalAccessibleMedia > 0
            ? '${stats.totalAccessibleMedia} items'
            : null,
        route: '${AppRoutes.swipe}?mode=quick',
      ),
      _CategoryItem(
        title: 'Photos',
        description: 'Review your photo gallery',
        icon: Icons.photo_outlined,
        color: AppColors.secondaryPurple,
        count: stats.photoCount > 0 ? '${stats.photoCount} items' : null,
        route: '${AppRoutes.swipe}?mode=photos',
      ),
      _CategoryItem(
        title: 'Videos',
        description: 'Find and review videos',
        icon: Icons.videocam_outlined,
        color: AppColors.pinkAccent,
        count: stats.videoCount > 0 ? '${stats.videoCount} items' : null,
        route: '${AppRoutes.swipe}?mode=videos',
      ),
      _CategoryItem(
        title: 'Screenshots',
        description: 'Review screenshots',
        icon: Icons.screenshot_outlined,
        color: AppColors.info,
        count: stats.screenshotCount > 0
            ? '${stats.screenshotCount} items'
            : null,
        route: '${AppRoutes.swipe}?mode=screenshots',
      ),
      const _CategoryItem(
        title: 'Duplicates',
        description: 'Identify identical copies',
        icon: Icons.copy_all_rounded,
        color: AppColors.warning,
        route: AppRoutes.duplicates,
      ),
      const _CategoryItem(
        title: 'Similar Media',
        description: 'Compare similar content',
        icon: Icons.layers_outlined,
        color: AppColors.secondaryPurple,
        route: AppRoutes.similar,
      ),
      const _CategoryItem(
        title: 'Large Files',
        description: 'Storage-heavy media',
        icon: Icons.sd_storage_outlined,
        color: AppColors.delete,
        route: '${AppRoutes.swipe}?mode=large',
      ),
      const _CategoryItem(
        title: 'Old Media',
        description: 'Older photos & videos',
        icon: Icons.calendar_today_outlined,
        color: AppColors.success,
        route: '${AppRoutes.swipe}?mode=old',
      ),
      _CategoryItem(
        title: 'Albums',
        description: 'Clean a selected album',
        icon: Icons.folder_outlined,
        color: AppColors.secondaryPurple,
        count: stats.albumCount > 0 ? '${stats.albumCount} albums' : null,
        route: AppRoutes.albums,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Explore Cleaning Tools',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        Text(
          'Choose what you want to review.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.md,
            mainAxisSpacing: AppSpacing.md,
            childAspectRatio: 1.15,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return SwipeCleanCard(
              onTap: () => context.push(item.route),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconContainer(
                        icon: item.icon,
                        color: item.color,
                        size: 38,
                      ),
                      if (item.count != null)
                        Flexible(
                          child: Text(
                            item.count!,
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
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        item.description,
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
    );
  }

  Widget _buildRecentActivity(
    BuildContext context,
    AsyncValue<List<CleaningSessionRecord>> activityAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recent Activity', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        activityAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryViolet),
          ),
          error: (_, __) => SwipeCleanCard(
            child: Text(
              'Unable to load recent activity.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          data: (records) {
            if (records.isEmpty) {
              return SwipeCleanCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No cleaning sessions yet.',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Your cleaning activity will appear here.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GradientButton(
                      label: 'Start Cleaning',
                      onPressed: () =>
                          context.push('${AppRoutes.swipe}?mode=quick'),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: records.map((r) {
                final date = DateFormat.yMMMd().format(
                  DateTime.fromMillisecondsSinceEpoch(r.timestampMs),
                );
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SwipeCleanCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.sessionName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              date,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${r.photosReviewed} photos • ${r.videosReviewed} videos • Freed ${ByteFormatter.format(r.bytesRecovered)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _BreakdownChip extends StatelessWidget {
  const _BreakdownChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryItem {
  const _CategoryItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.route,
    this.count,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final String route;
  final String? count;
}
