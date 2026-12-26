import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../../../data/database/app_database.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _filter = 'All';

  void _showSessionDetail(CleaningSessionRecord r) {
    final date = DateFormat.yMMMd()
        .add_jm()
        .format(DateTime.fromMillisecondsSinceEpoch(r.timestampMs));
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondaryBackground,
        title: Text(r.sessionName,
            style: const TextStyle(color: AppColors.textPrimary)),
        content: Text(
          'Date: $date\n'
          'Photos: ${r.photosReviewed}\n'
          'Videos: ${r.videosReviewed}\n'
          'Confirmed processed: ${r.itemsQueued}\n'
          'Estimated size: ${ByteFormatter.format(r.bytesRecovered)}',
          style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close',
                style: TextStyle(color: AppColors.primaryViolet)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final historyAsync = ref.watch(allHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(allHistoryProvider),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: historyAsync.when(
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primaryViolet),
          ),
          error: (_, __) => const Center(child: Text('Unable to load history.')),
          data: (records) {
            final filtered = records.where((r) {
              if (_filter == 'Trash') {
                return r.sessionName.toLowerCase().contains('trash');
              }
              if (_filter == 'Deleted') {
                return r.sessionName.toLowerCase().contains('deletion');
              }
              return true;
            }).toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: ['All', 'Deleted', 'Trash'].map((label) {
                      final selected = _filter == label;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(label),
                          selected: selected,
                          selectedColor:
                              AppColors.primaryViolet.withValues(alpha: 0.3),
                          onSelected: (_) => setState(() => _filter = label),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxl),
                          child: Center(
                            child: SwipeCleanCard(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const IconContainer(
                                    icon: Icons.history_rounded,
                                    color: AppColors.primaryViolet,
                                    size: 64,
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  Text('No Cleaning History Yet',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Confirmed deletion and trash operations will appear here.',
                                    style:
                                        Theme.of(context).textTheme.bodyMedium,
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, index) {
                            final r = filtered[index];
                            final date = DateFormat.yMMMd().add_jm().format(
                                  DateTime.fromMillisecondsSinceEpoch(
                                      r.timestampMs),
                                );
                            return SwipeCleanCard(
                              onTap: () => _showSessionDetail(r),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(r.sessionName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${r.photosReviewed} photos • ${r.videosReviewed} videos • '
                                    '${ByteFormatter.format(r.bytesRecovered)} (est.)',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                  Text(date,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                ],
                              ),
                            );
                          },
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
