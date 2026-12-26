import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../services/duplicate_analysis_service.dart';

class DuplicatesAnalysisScreen extends ConsumerWidget {
  const DuplicatesAnalysisScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(duplicateAnalysisProvider);
    final controller = ref.read(duplicateAnalysisProvider.notifier);

    return DefaultTabController(
      length: 4,
      initialIndex: initialTab,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => context.pop(),
          ),
          title: const Text('Smart Analysis'),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Deletion Queue',
              onPressed: () => context.push(AppRoutes.deletionQueue),
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            indicatorColor: AppColors.primaryViolet,
            labelColor: AppColors.textPrimary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              Tab(text: 'Exact Duplicates'),
              Tab(text: 'Similar Photos'),
              Tab(text: 'Similar Videos'),
              Tab(text: 'History'),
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
              _ExactDuplicatesTab(state: state, controller: controller),
              const _InfoLimitationTab(
                icon: Icons.layers_outlined,
                title: 'Similar Photos',
                message:
                    'Perceptual image similarity (dHash/pHash) is not yet enabled in this build. '
                    'No similarity results are fabricated. Exact SHA-256 duplicates are available in the first tab.',
              ),
              _SimilarVideosTab(state: state, controller: controller),
              _AnalysisHistoryTab(history: state.history),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExactDuplicatesTab extends StatelessWidget {
  const _ExactDuplicatesTab({
    required this.state,
    required this.controller,
  });

  final DuplicateAnalysisState state;
  final DuplicateAnalysisController controller;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        SwipeCleanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Exact Duplicate Detection',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                state.statusMessage,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (state.groups.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '${state.groups.length} groups • ${state.totalDuplicateFiles} files • '
                  'Potential redundant: ${ByteFormatter.format(state.potentialRedundantBytes)}',
                  style: const TextStyle(
                    color: AppColors.primaryViolet,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  state.errorMessage!,
                  style: const TextStyle(color: AppColors.delete, fontSize: 12),
                ),
              ],
              if (state.isRunning) ...[
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: state.progress,
                    minHeight: 6,
                    backgroundColor: AppColors.cardElevated,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primaryViolet,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              GradientButton(
                label: state.isRunning ? 'Cancel Analysis' : 'Analyse Gallery',
                icon: state.isRunning
                    ? Icons.stop_rounded
                    : Icons.search_rounded,
                onPressed: state.isRunning
                    ? controller.cancelAnalysis
                    : controller.runExactDuplicateScan,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ...state.groups.map(
          (group) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _DuplicateGroupCard(group: group, controller: controller),
          ),
        ),
      ],
    );
  }
}

class _DuplicateGroupCard extends StatelessWidget {
  const _DuplicateGroupCard({
    required this.group,
    required this.controller,
  });

  final DuplicateGroup group;
  final DuplicateAnalysisController controller;

  @override
  Widget build(BuildContext context) {
    return SwipeCleanCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${group.assets.length} Identical ${group.isVideoGroup ? "Videos" : "Photos"}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                ByteFormatter.format(group.redundantBytes),
                style: const TextStyle(
                  color: AppColors.warning,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Each copy: ${ByteFormatter.format(group.sizeBytes)} • SHA-256 verified',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: group.assets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final asset = group.assets[idx];
                return Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 64,
                        height: 64,
                        child: FutureBuilder<Uint8List?>(
                          future: asset.thumbnailDataWithSize(
                              const ThumbnailSize(180, 180)),
                          builder: (context, snap) {
                            final bytes = snap.data;
                            if (bytes == null) {
                              return Container(color: AppColors.cardElevated);
                            }
                            return Image.memory(bytes, fit: BoxFit.cover);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    GestureDetector(
                      onTap: () async {
                        await controller.queueAssetForDeletion(
                            asset, group.sizeBytes);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Added copy to deletion queue.'),
                              duration: Duration(seconds: 1),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        'Queue',
                        style: TextStyle(
                          color: AppColors.delete,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SimilarVideosTab extends StatelessWidget {
  const _SimilarVideosTab({
    required this.state,
    required this.controller,
  });

  final DuplicateAnalysisState state;
  final DuplicateAnalysisController controller;

  @override
  Widget build(BuildContext context) {
    final videoGroups = state.groups.where((g) => g.isVideoGroup).toList();
    if (videoGroups.isEmpty) {
      return const _InfoLimitationTab(
        icon: Icons.videocam_outlined,
        title: 'Similar Videos',
        message:
            'Exact video duplicates are detected via SHA-256 when you run "Analyse Gallery". '
            'Advanced frame-based video similarity is deferred to a future stage.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: videoGroups
          .map((g) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                child: _DuplicateGroupCard(group: g, controller: controller),
              ))
          .toList(),
    );
  }
}

class _AnalysisHistoryTab extends StatelessWidget {
  const _AnalysisHistoryTab({required this.history});

  final List<AnalysisRunRecord> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return const _InfoLimitationTab(
        icon: Icons.history_rounded,
        title: 'No Analysis Runs Yet',
        message: 'Run "Analyse Gallery" to record exact duplicate scans here.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: history.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final r = history[index];
        final date = DateFormat.yMMMd()
            .add_jm()
            .format(DateTime.fromMillisecondsSinceEpoch(r.timestampMs));
        return SwipeCleanCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(date, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Scanned ${r.filesScanned} files • ${r.duplicateGroups} groups • '
                '${ByteFormatter.format(r.redundantBytes)} potential redundant',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _InfoLimitationTab extends StatelessWidget {
  const _InfoLimitationTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Center(
        child: SwipeCleanCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconContainer(icon: icon, color: AppColors.primaryViolet, size: 64),
              const SizedBox(height: AppSpacing.md),
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
