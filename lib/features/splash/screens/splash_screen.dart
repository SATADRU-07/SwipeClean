import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_config.dart';
import '../../../app/router.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _fadeAnimation = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _scaleAnimation = Tween<double>(begin: 0.86, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _controller.forward();
    _navigateNext();
  }

  Future<void> _navigateNext() async {
    await Future<void>.delayed(const Duration(milliseconds: 1450));
    if (!mounted) return;

    final prefs = ref.read(preferencesServiceProvider);
    if (!prefs.isOnboardingCompleted) {
      context.go(AppRoutes.onboarding);
      return;
    }

    final permissionStatus =
        await ref.read(mediaPermissionServiceProvider).checkPermissionStatus();
    if (!mounted) return;

    ref.read(mediaAccessStatusProvider.notifier).state = permissionStatus;
    if (permissionStatus.hasAnyAccess) {
      context.go(AppRoutes.home);
    } else {
      context.go(AppRoutes.permissions);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      gradient: AppColors.primaryGradient,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: AppColors.borderGlow, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryViolet.withValues(alpha: 0.45),
                          blurRadius: 34,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.photo_library_rounded,
                      size: 48,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                SlideTransition(
                  position: _slideAnimation,
                  child: Column(
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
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
                      const SizedBox(height: 10),
                      Text(
                        AppConfig.tagline,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              letterSpacing: 0.2,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 52),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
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
