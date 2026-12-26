import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';

class PreparingGalleryScreen extends ConsumerStatefulWidget {
  const PreparingGalleryScreen({super.key});

  @override
  ConsumerState<PreparingGalleryScreen> createState() =>
      _PreparingGalleryScreenState();
}

class _PreparingGalleryScreenState
    extends ConsumerState<PreparingGalleryScreen> {
  @override
  void initState() {
    super.initState();
    _prepareGallery();
  }

  Future<void> _prepareGallery() async {
    final status =
        await ref.read(mediaPermissionServiceProvider).checkPermissionStatus();
    if (!mounted) return;
    ref.read(mediaAccessStatusProvider.notifier).state = status;

    if (status.hasAnyAccess) {
      // Asynchronously warm up the accessible album paths without blocking UI.
      await PhotoManager.getAssetPathList(
        type: RequestType.common,
        hasAll: true,
      );
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const IconContainer(
                  icon: Icons.auto_awesome_rounded,
                  color: AppColors.secondaryPurple,
                  size: 80,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Preparing Your Gallery',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Getting your accessible photos and videos ready.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xxl),
                const SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: AppColors.secondaryPurple,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
