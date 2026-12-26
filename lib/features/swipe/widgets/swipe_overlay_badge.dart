import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/swipe_models.dart';

class SwipeOverlayBadge extends StatelessWidget {
  const SwipeOverlayBadge({
    super.key,
    required this.action,
    required this.intensity,
  });

  final SwipeAction action;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final clamped = intensity.clamp(0.0, 1.0);
    if (clamped <= 0.05) return const SizedBox.shrink();

    final (label, icon, color, alignment) = switch (action) {
      SwipeAction.delete => (
          'DELETE',
          Icons.delete_outline_rounded,
          AppColors.delete,
          Alignment.centerRight,
        ),
      SwipeAction.keep => (
          'KEEP',
          Icons.check_circle_outline_rounded,
          AppColors.success,
          Alignment.centerLeft,
        ),
      SwipeAction.favourite => (
          'FAVOURITE',
          Icons.star_rounded,
          AppColors.secondaryPurple,
          Alignment.bottomCenter,
        ),
      SwipeAction.skip => (
          'SKIP',
          Icons.keyboard_arrow_down_rounded,
          AppColors.warning,
          Alignment.topCenter,
        ),
    };

    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            color: color.withValues(alpha: 0.16 * clamped),
            border: Border.all(
              color: color.withValues(alpha: 0.9 * clamped),
              width: 2.5,
            ),
          ),
          alignment: alignment,
          padding: const EdgeInsets.all(24),
          child: Opacity(
            opacity: clamped,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.background.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
