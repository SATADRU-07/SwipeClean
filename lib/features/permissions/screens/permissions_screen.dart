import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen>
    with WidgetsBindingObserver {
  bool _isRequesting = false;
  MediaAccessStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkCurrentStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkCurrentStatus(navigateIfGranted: true);
    }
  }

  Future<void> _checkCurrentStatus({bool navigateIfGranted = false}) async {
    final status =
        await ref.read(mediaPermissionServiceProvider).checkPermissionStatus();
    if (!mounted) return;
    ref.read(mediaAccessStatusProvider.notifier).state = status;
    setState(() => _lastStatus = status);

    if (navigateIfGranted && status.hasAnyAccess) {
      context.go(AppRoutes.preparingGallery);
    }
  }

  Future<void> _requestMediaAccess() async {
    setState(() => _isRequesting = true);
    final prefs = ref.read(preferencesServiceProvider);
    await prefs.setPermissionExplanationCompleted(true);

    final status =
        await ref.read(mediaPermissionServiceProvider).requestPermission();
    if (!mounted) return;

    ref.read(mediaAccessStatusProvider.notifier).state = status;
    setState(() {
      _isRequesting = false;
      _lastStatus = status;
    });

    if (status.hasAnyAccess) {
      context.go(AppRoutes.preparingGallery);
    }
  }

  Future<void> _skipForNow() async {
    await ref
        .read(preferencesServiceProvider)
        .setPermissionExplanationCompleted(true);
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final isDenied = _lastStatus == MediaAccessStatus.denied ||
        _lastStatus == MediaAccessStatus.restricted;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.xxl),
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.lg),
                const IconContainer(
                  icon: Icons.perm_media_rounded,
                  color: AppColors.secondaryPurple,
                  size: 84,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  "Let's Organise Your Gallery",
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'SwipeClean needs access to your photos and videos so it can scan your gallery and help you find media worth reviewing.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xl),
                const SwipeCleanCard(
                  child: Column(
                    children: [
                      _ExplanationRow(
                        icon: Icons.photo_library_outlined,
                        title: 'Scan Your Gallery',
                        description:
                            'Find and organise accessible photos and videos on your device.',
                      ),
                      SizedBox(height: AppSpacing.md),
                      _ExplanationRow(
                        icon: Icons.auto_awesome_outlined,
                        title: 'Discover Unwanted Media',
                        description:
                            'Identify duplicate files, large videos, screenshots and similar media.',
                      ),
                      SizedBox(height: AppSpacing.md),
                      _ExplanationRow(
                        icon: Icons.lock_outline_rounded,
                        title: 'Your Privacy Matters',
                        description:
                            'Your gallery is processed locally wherever practical. Your personal media is not uploaded by default.',
                      ),
                    ],
                  ),
                ),
                if (isDenied) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SwipeCleanCard(
                    borderColor: AppColors.delete.withValues(alpha: 0.5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Media Access Denied',
                          style: TextStyle(
                            color: AppColors.delete,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Gallery features require photo and video access. You can retry or open Android Settings to enable permission.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        TextButton(
                          onPressed: () => ref
                              .read(mediaPermissionServiceProvider)
                              .openAppSettings(),
                          child: const Text(
                            'Open Settings',
                            style: TextStyle(color: AppColors.secondaryPurple),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
                GradientButton(
                  label: isDenied ? 'Retry Access' : 'Allow Media Access',
                  onPressed: _isRequesting ? null : _requestMediaAccess,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _skipForNow,
                  child: const Text(
                    'Not Now',
                    style: TextStyle(color: AppColors.textSecondary),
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

class _ExplanationRow extends StatelessWidget {
  const _ExplanationRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconContainer(icon: icon, color: AppColors.secondaryPurple, size: 40),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(description, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}
