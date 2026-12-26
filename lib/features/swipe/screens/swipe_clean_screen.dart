import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../controllers/swipe_controller.dart';
import '../models/swipe_models.dart';
import '../widgets/media_card_view.dart';
import '../widgets/swipe_overlay_badge.dart';
import '../widgets/swipe_session_complete.dart';

class SwipeCleanScreen extends ConsumerStatefulWidget {
  const SwipeCleanScreen({
    super.key,
    required this.mode,
    this.albumId,
    this.albumName,
    this.dateFilter = 'all',
    this.sortOption = 'newest',
  });

  final String mode;
  final String? albumId;
  final String? albumName;
  final String dateFilter;
  final String sortOption;

  @override
  ConsumerState<SwipeCleanScreen> createState() => _SwipeCleanScreenState();
}

class _SwipeCleanScreenState extends ConsumerState<SwipeCleanScreen>
    with WidgetsBindingObserver {
  Offset _dragOffset = Offset.zero;
  bool _actionLocked = false;

  static const double _swipeThreshold = 95.0;

  SwipeRequest get _request => SwipeRequest(
        mode: widget.mode,
        albumId: widget.albumId,
        dateFilter: widget.dateFilter,
        sortOption: widget.sortOption,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(mediaPermissionServiceProvider).checkPermissionStatus().then((status) {
        if (!mounted) return;
        ref.read(mediaAccessStatusProvider.notifier).state = status;
        if (!status.hasAnyAccess) {
          ref.read(swipeControllerProvider(_request).notifier).loadSession();
        }
      });
    }
  }

  String get _modeLabel {
    if (widget.albumName != null && widget.albumName!.isNotEmpty) {
      return widget.albumName!;
    }
    return switch (widget.mode) {
      'photos' => 'Photos',
      'videos' => 'Videos',
      'screenshots' => 'Screenshots',
      'large' => 'Large Files',
      'old' => 'Old Media',
      'downloads' => 'Downloads',
      _ => 'All Media',
    };
  }

  SwipeAction? _activeDragAction() {
    final dx = _dragOffset.dx;
    final dy = _dragOffset.dy;
    if (dx.abs() < 12 && dy.abs() < 12) return null;
    if (dx.abs() >= dy.abs()) {
      return dx < 0 ? SwipeAction.delete : SwipeAction.keep;
    }
    return dy < 0 ? SwipeAction.favourite : SwipeAction.skip;
  }

  double _dragIntensity() {
    final distance = _dragOffset.dx.abs() >= _dragOffset.dy.abs()
        ? _dragOffset.dx.abs()
        : _dragOffset.dy.abs();
    return (distance / _swipeThreshold).clamp(0.0, 1.0);
  }

  Future<void> _triggerAction(SwipeAction action) async {
    if (_actionLocked) return;
    _actionLocked = true;
    await HapticFeedback.lightImpact();
    await ref
        .read(swipeControllerProvider(_request).notifier)
        .performAction(action);
    if (mounted) {
      setState(() {
        _dragOffset = Offset.zero;
        _actionLocked = false;
      });
    }
  }

  Future<void> _triggerUndo() async {
    if (_actionLocked) return;
    await HapticFeedback.selectionClick();
    await ref
        .read(swipeControllerProvider(_request).notifier)
        .undoLastAction();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    if (_actionLocked) return;
    setState(() => _dragOffset += details.delta);
  }

  void _onPanEnd(DragEndDetails details) {
    if (_actionLocked) return;
    final action = _activeDragAction();
    final intensity = _dragIntensity();
    if (action != null && intensity >= 1.0) {
      _triggerAction(action);
    } else {
      setState(() => _dragOffset = Offset.zero);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(swipeControllerProvider(_request));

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
            const Text('Clean Your Gallery', style: TextStyle(fontSize: 17)),
            Text(
              state.totalCount > 0
                  ? '$_modeLabel • ${state.reviewedCount}/${state.totalCount}'
                  : _modeLabel,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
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
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: SafeArea(
          child: _buildBody(context, state),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, SwipeSessionState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primaryViolet),
      );
    }

    if (state.permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: SwipeCleanCard(
            borderColor: AppColors.delete.withValues(alpha: 0.5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IconContainer(
                  icon: Icons.perm_media_outlined,
                  color: AppColors.delete,
                  size: 64,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Media Access Required',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Grant photo and video access to review your gallery.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                GradientButton(
                  label: 'Grant Access',
                  onPressed: () => context.go(AppRoutes.permissions),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: SwipeCleanCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(state.errorMessage!, textAlign: TextAlign.center),
                const SizedBox(height: AppSpacing.lg),
                GradientButton(
                  label: 'Retry',
                  onPressed: () => ref
                      .read(swipeControllerProvider(_request).notifier)
                      .loadSession(),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: SwipeCleanCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IconContainer(
                  icon: Icons.photo_library_outlined,
                  color: AppColors.secondaryPurple,
                  size: 68,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Nothing Left to Review',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                Text(
                  'All accessible $_modeLabel items have been reviewed or none were found.',
                  style: Theme.of(context).textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.lg),
                GradientButton(
                  label: 'Review Again',
                  onPressed: () => ref
                      .read(swipeControllerProvider(_request).notifier)
                      .loadSession(includeReviewed: true),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  onPressed: () => context.push(AppRoutes.deletionQueue),
                  child: const Text(
                    'View Deletion Queue',
                    style: TextStyle(color: AppColors.secondaryPurple),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state.isComplete) {
      return SwipeSessionComplete(
        state: state,
        onReviewAgain: () => ref
            .read(swipeControllerProvider(_request).notifier)
            .loadSession(includeReviewed: true),
        onViewQueue: () => context.push(AppRoutes.deletionQueue),
        onBackHome: () => context.go(AppRoutes.home),
      );
    }

    final currentAsset = state.currentItem!;
    final dragAction = _activeDragAction();
    final dragIntensity = _dragIntensity();
    final progress =
        state.totalCount > 0 ? state.reviewedCount / state.totalCount : 0.0;
    final rotation = (_dragOffset.dx / 650).clamp(-0.18, 0.18);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: AppColors.cardElevated,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.secondaryPurple,
                  ),
                ),
              ),
              if (state.isLimitedAccess) ...[
                const SizedBox(height: 6),
                const Text(
                  'Limited access — reviewing selected media only',
                  style: TextStyle(color: AppColors.warning, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Stack(
              children: [
                if (state.nextItem != null)
                  Transform.scale(
                    scale: 0.95,
                    child: Opacity(
                      opacity: 0.55,
                      child: MediaCardView(
                        asset: state.nextItem!,
                        isActive: false,
                      ),
                    ),
                  ),
                GestureDetector(
                  onPanUpdate: _onPanUpdate,
                  onPanEnd: _onPanEnd,
                  child: Transform.translate(
                    offset: _dragOffset,
                    child: Transform.rotate(
                      angle: rotation,
                      child: Stack(
                        children: [
                          MediaCardView(
                            asset: currentAsset,
                            isActive: true,
                          ),
                          if (dragAction != null)
                            SwipeOverlayBadge(
                              action: dragAction,
                              intensity: dragIntensity,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildMetadataStrip(context, currentAsset),
        const SizedBox(height: AppSpacing.md),
        _buildActionButtons(state),
        const SizedBox(height: AppSpacing.lg),
      ],
    );
  }

  Widget _buildMetadataStrip(BuildContext context, AssetEntity asset) {
    final isVideo = asset.type == AssetType.video;
    final dateLabel = DateFormat.yMMMd().format(asset.createDateTime);
    final res = (asset.width > 0 && asset.height > 0)
        ? '${asset.width} × ${asset.height}'
        : null;

    final details = [
      isVideo ? 'Video' : 'Photo',
      dateLabel,
      if (res != null) res,
      if (isVideo) formatVideoDuration(asset.duration),
    ].join(' • ');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        children: [
          Text(
            asset.title ?? (isVideo ? 'Video' : 'Photo'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 2),
          Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(SwipeSessionState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _ActionCircleButton(
            icon: Icons.delete_outline_rounded,
            color: AppColors.delete,
            tooltip: 'Queue Delete',
            size: 56,
            onTap: () => _triggerAction(SwipeAction.delete),
          ),
          _ActionCircleButton(
            icon: Icons.undo_rounded,
            color: AppColors.textSecondary,
            tooltip: 'Undo',
            size: 46,
            enabled: state.canUndo,
            onTap: _triggerUndo,
          ),
          _ActionCircleButton(
            icon: Icons.keyboard_arrow_down_rounded,
            color: AppColors.warning,
            tooltip: 'Skip',
            size: 46,
            onTap: () => _triggerAction(SwipeAction.skip),
          ),
          _ActionCircleButton(
            icon: Icons.star_outline_rounded,
            color: AppColors.secondaryPurple,
            tooltip: 'Favourite',
            size: 46,
            onTap: () => _triggerAction(SwipeAction.favourite),
          ),
          _ActionCircleButton(
            icon: Icons.check_rounded,
            color: AppColors.success,
            tooltip: 'Keep',
            size: 56,
            onTap: () => _triggerAction(SwipeAction.keep),
          ),
        ],
      ),
    );
  }
}

class _ActionCircleButton extends StatelessWidget {
  const _ActionCircleButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.size,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final Color color;
  final String tooltip;
  final double size;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = enabled ? color : AppColors.textMuted;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: effectiveColor.withValues(alpha: 0.14),
            border: Border.all(
              color: effectiveColor.withValues(alpha: enabled ? 0.85 : 0.35),
              width: 1.5,
            ),
          ),
          child: Icon(icon, color: effectiveColor, size: size * 0.48),
        ),
      ),
    );
  }
}
