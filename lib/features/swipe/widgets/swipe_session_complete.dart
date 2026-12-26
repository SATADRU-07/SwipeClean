import 'package:flutter/material.dart';

import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/byte_formatter.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../models/swipe_models.dart';

class SwipeSessionComplete extends StatelessWidget {
  const SwipeSessionComplete({
    super.key,
    required this.state,
    required this.onReviewAgain,
    required this.onViewQueue,
    required this.onBackHome,
  });

  final SwipeSessionState state;
  final VoidCallback onReviewAgain;
  final VoidCallback onViewQueue;
  final VoidCallback onBackHome;

  @override
  Widget build(BuildContext context) {
    final queuedSize = ByteFormatter.format(state.queuedEstimatedBytes);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        children: [
          const SizedBox(height: AppSpacing.lg),
          const IconContainer(
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
            size: 84,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Session Complete!',
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Estimated storage in deletion queue: $queuedSize\n(Nothing has been deleted yet.)',
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          SwipeCleanCard(
            child: Column(
              children: [
                _StatRow('Photos Reviewed', '${state.photosReviewed}'),
                _StatRow('Videos Reviewed', '${state.videosReviewed}'),
                _StatRow('Kept', '${state.keptCount}', color: AppColors.success),
                _StatRow('Queued for Deletion', '${state.queuedCount}', color: AppColors.delete),
                _StatRow('Favourited', '${state.favouriteCount}', color: AppColors.secondaryPurple),
                _StatRow('Skipped', '${state.skippedCount}', color: AppColors.warning),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          GradientButton(
            label: 'View Deletion Queue (${state.queuedCount})',
            subtitle: queuedSize,
            onPressed: onViewQueue,
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: onReviewAgain,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: const BorderSide(color: AppColors.border),
              foregroundColor: AppColors.textPrimary,
            ),
            child: const Text('Review Again'),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextButton(
            onPressed: onBackHome,
            child: const Text(
              'Return to Dashboard',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value, {this.color = AppColors.textPrimary});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
