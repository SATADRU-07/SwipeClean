import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/services/gallery_stats_service.dart';
import '../../../core/services/storage_info_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../services/analytics_service.dart';

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storageAsync = ref.watch(deviceStorageInfoProvider);
    final statsAsync = ref.watch(galleryStatsProvider);
    final activityAsync = ref.watch(activityAnalyticsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your Gallery Insights', style: TextStyle(fontSize: 19)),
              Text(
                'Understand your storage and cleaning progress.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh',
              onPressed: () {
                ref.invalidate(deviceStorageInfoProvider);
                ref.invalidate(galleryStatsProvider);
                ref.invalidate(activityAnalyticsProvider);
              },
            ),
          ],
          bottom: const TabBar(
            indicatorColor: AppColors.primaryViolet,
            labelColor: AppColors.textPrimary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: 'Storage'),
              Tab(text: 'Activity'),
              Tab(text: 'Trends'),
            ],
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            gradient: AppColors.backgroundGlow,
          ),
          child: TabBarView(
            children: [
              _StorageTab(storageAsync: storageAsync, statsAsync: statsAsync),
              _ActivityTab(activityAsync: activityAsync),
              _TrendsTab(statsAsync: statsAsync, activityAsync: activityAsync),
            ],
          ),
        ),
      ),
    );
  }
}

class _StorageTab extends StatelessWidget {
  const _StorageTab({
    required this.storageAsync,
    required this.statsAsync,
  });

  final AsyncValue<DeviceStorageInfo?> storageAsync;
  final AsyncValue<GalleryStats> statsAsync;

  @override
  Widget build(BuildContext context) {
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;
    final totalMedia = stats.totalAccessibleMedia;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SwipeCleanCard(
          child: storageAsync.when(
            loading: () => const SizedBox(
              height: 180,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primaryViolet),
              ),
            ),
            error: (_, __) => const Text('Device storage unavailable.'),
            data: (info) {
              final used =
                  info != null ? ByteFormatter.format(info.usedBytes) : '—';
              final total =
                  info != null ? ByteFormatter.format(info.totalBytes) : '—';
              final free =
                  info != null ? ByteFormatter.format(info.freeBytes) : '—';

              return Column(
                children: [
                  StorageRingIndicator(
                    progress: info?.usedRatio ?? 0.0,
                    centerLabel: info != null ? '${info.usedPercent}%' : '—',
                    subLabel: 'device used',
                    size: 152,
                    strokeWidth: 14,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '$used used of $total • $free free',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Device-wide storage reported by Android',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        SwipeCleanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Accessible Media Distribution',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (stats.isLimitedAccess)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Limited media access — counts reflect selected media only.',
                    style: TextStyle(color: AppColors.warning, fontSize: 12),
                  ),
                ),
              if (totalMedia == 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No accessible media found yet.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                )
              else ...[
                SizedBox(
                  height: 170,
                  child: PieChart(
                    PieChartData(
                      centerSpaceRadius: 46,
                      sectionsSpace: 2,
                      sections: [
                        PieChartSectionData(
                          value: stats.photoCount.toDouble(),
                          color: AppColors.primaryViolet,
                          title: '',
                          radius: 26,
                        ),
                        PieChartSectionData(
                          value: stats.videoCount.toDouble(),
                          color: AppColors.secondaryPurple,
                          title: '',
                          radius: 26,
                        ),
                        if (stats.screenshotCount > 0)
                          PieChartSectionData(
                            value: stats.screenshotCount.toDouble(),
                            color: AppColors.warning,
                            title: '',
                            radius: 26,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                _LegendRow('Photos', stats.photoCount, AppColors.primaryViolet),
                _LegendRow('Videos', stats.videoCount, AppColors.secondaryPurple),
                _LegendRow(
                    'Screenshots', stats.screenshotCount, AppColors.warning),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Text(
            '$count item${count == 1 ? '' : 's'}',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityTab extends StatelessWidget {
  const _ActivityTab({required this.activityAsync});

  final AsyncValue<ActivityAnalytics> activityAsync;

  @override
  Widget build(BuildContext context) {
    return activityAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryViolet),
      ),
      error: (_, __) => const Center(child: Text('Unable to load activity.')),
      data: (a) => ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SwipeCleanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Review Activity',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                _MetricLine('Total Reviewed', '${a.totalReviewed}'),
                _MetricLine('Kept', '${a.keptCount}', color: AppColors.success),
                _MetricLine('Favourited', '${a.favouritedCount}',
                    color: AppColors.primaryViolet),
                _MetricLine('Skipped', '${a.skippedCount}',
                    color: AppColors.warning),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SwipeCleanCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Queued vs Confirmed Deletions',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppSpacing.md),
                _MetricLine('Currently Queued', '${a.queuedCount}',
                    color: AppColors.warning),
                _MetricLine(
                  'Potential Savings (Queued)',
                  ByteFormatter.format(a.queuedEstimatedBytes),
                  color: AppColors.warning,
                ),
                const Divider(color: AppColors.border, height: 20),
                _MetricLine('Confirmed Deleted Items',
                    '${a.confirmedDeletedItems}',
                    color: AppColors.delete),
                _MetricLine(
                  'Confirmed Deleted (est.)',
                  ByteFormatter.format(a.confirmedDeletedBytes),
                  color: AppColors.success,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendsTab extends StatelessWidget {
  const _TrendsTab({
    required this.statsAsync,
    required this.activityAsync,
  });

  final AsyncValue<GalleryStats> statsAsync;
  final AsyncValue<ActivityAnalytics> activityAsync;

  @override
  Widget build(BuildContext context) {
    final stats = statsAsync.valueOrNull ?? GalleryStats.empty;
    final activity = activityAsync.valueOrNull;
    final total = stats.totalAccessibleMedia;
    final reviewed = activity?.totalReviewed ?? 0;
    final pct = total > 0 ? (reviewed / total).clamp(0.0, 1.0) : 0.0;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SwipeCleanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Gallery Review Progress',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: pct,
                  minHeight: 8,
                  backgroundColor: AppColors.cardElevated,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryViolet,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${(pct * 100).round()}% of accessible media reviewed ($reviewed / $total)',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SwipeCleanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Storage Trends Over Time',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                'Historical storage trends will appear here as SwipeClean records future measurements. No historical data is fabricated.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricLine extends StatelessWidget {
  const _MetricLine(this.label, this.value,
      {this.color = AppColors.textPrimary});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
