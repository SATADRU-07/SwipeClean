import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _currentPage = 0;
  static const int _totalPages = 4;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final prefs = ref.read(preferencesServiceProvider);
    await prefs.setOnboardingCompleted(true);
    await prefs.setHasEnteredApp(true);
    if (!mounted) return;
    context.go(AppRoutes.permissions);
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _totalPages - 1;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_currentPage > 0)
                      TextButton.icon(
                        onPressed: _previousPage,
                        icon: const Icon(Icons.arrow_back_rounded, size: 18),
                        label: const Text('Previous'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                        ),
                      )
                    else
                      const SizedBox(width: 96),
                    if (!isLast)
                      TextButton(
                        onPressed: _completeOnboarding,
                        child: const Text(
                          'Skip',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      )
                    else
                      const SizedBox(width: 64),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) => setState(() => _currentPage = index),
                  children: const [
                    _OnboardingSlide(
                      title: 'Your Gallery,\nSimplified',
                      description:
                          'Your phone is filled with photos and videos. SwipeClean helps you review them one at a time and decide what deserves to stay.',
                      illustration: _StackedCardsIllustration(),
                    ),
                    _OnboardingSlide(
                      title: 'Swipe to Decide',
                      description:
                          'Four simple gestures help you organise your gallery faster. Keep your memories and queue unwanted media for deletion.',
                      illustration: _SwipeGesturesIllustration(),
                    ),
                    _OnboardingSlide(
                      title: 'Smart Cleaning Tools',
                      description:
                          'Find duplicate photos, similar images, large videos and unnecessary screenshots with dedicated cleaning tools.',
                      illustration: _SmartToolsIllustration(),
                    ),
                    _OnboardingSlide(
                      title: 'Reclaim Your Storage',
                      description:
                          'Review unwanted media, make informed deletion decisions and keep your gallery organised.',
                      illustration: _StorageIllustration(),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xxl,
                  AppSpacing.md,
                  AppSpacing.xxl,
                  AppSpacing.xxl,
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_totalPages, (index) {
                        final active = index == _currentPage;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: active ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.secondaryPurple
                                : AppColors.cardElevated,
                            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    GradientButton(
                      label: isLast ? 'Get Started' : 'Next',
                      icon: isLast
                          ? Icons.check_rounded
                          : Icons.arrow_forward_rounded,
                      onPressed: _nextPage,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.title,
    required this.description,
    required this.illustration,
  });

  final String title;
  final String description;
  final Widget illustration;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                illustration,
                const SizedBox(height: AppSpacing.xxl),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontSize: 28,
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StackedCardsIllustration extends StatelessWidget {
  const _StackedCardsIllustration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      width: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: -0.14,
            child: Container(
              width: 148,
              height: 184,
              decoration: BoxDecoration(
                color: AppColors.cardElevated,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
            ),
          ),
          Transform.rotate(
            angle: 0.12,
            child: Container(
              width: 148,
              height: 184,
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.border),
              ),
            ),
          ),
          Container(
            width: 158,
            height: 194,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.borderGlow, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryViolet.withValues(alpha: 0.35),
                  blurRadius: 28,
                ),
              ],
            ),
            child: const Icon(
              Icons.landscape_rounded,
              size: 64,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwipeGesturesIllustration extends StatelessWidget {
  const _SwipeGesturesIllustration();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconContainer(icon: Icons.delete_outline_rounded, color: AppColors.delete),
            SizedBox(width: AppSpacing.lg),
            IconContainer(
              icon: Icons.photo_rounded,
              color: AppColors.secondaryPurple,
              size: 76,
            ),
            SizedBox(width: AppSpacing.lg),
            IconContainer(icon: Icons.favorite_rounded, color: AppColors.success),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        SwipeCleanCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: const Column(
            children: [
              _GestureRow(
                icon: Icons.delete_outline_rounded,
                color: AppColors.delete,
                title: 'Swipe Left — Delete',
                subtitle: 'Added to review queue, not immediately deleted',
              ),
              SizedBox(height: AppSpacing.sm),
              _GestureRow(
                icon: Icons.check_circle_outline_rounded,
                color: AppColors.success,
                title: 'Swipe Right — Keep',
                subtitle: 'Marked as kept in your gallery',
              ),
              SizedBox(height: AppSpacing.sm),
              _GestureRow(
                icon: Icons.star_outline_rounded,
                color: AppColors.secondaryPurple,
                title: 'Swipe Up — Favourite',
                subtitle: 'Added to your favourites',
              ),
              SizedBox(height: AppSpacing.sm),
              _GestureRow(
                icon: Icons.keyboard_arrow_down_rounded,
                color: AppColors.warning,
                title: 'Swipe Down — Skip',
                subtitle: 'Review again later',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GestureRow extends StatelessWidget {
  const _GestureRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmartToolsIllustration extends StatelessWidget {
  const _SmartToolsIllustration();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.35,
      children: const [
        _ToolTile(icon: Icons.copy_all_rounded, label: 'Duplicate Finder'),
        _ToolTile(icon: Icons.videocam_rounded, label: 'Large Video Finder'),
        _ToolTile(icon: Icons.screenshot_rounded, label: 'Screenshot Cleaner'),
        _ToolTile(icon: Icons.auto_awesome_rounded, label: 'Smart Suggestions'),
      ],
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SwipeCleanCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconContainer(icon: icon, color: AppColors.secondaryPurple, size: 40),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StorageIllustration extends StatelessWidget {
  const _StorageIllustration();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const StorageRingIndicator(
          progress: 0.74,
          centerLabel: '74%',
          subLabel: 'Storage Used',
          size: 150,
          strokeWidth: 14,
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.photo_outlined, color: AppColors.secondaryPurple, size: 18),
            SizedBox(width: 6),
            Text('Photos', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            SizedBox(width: 20),
            Icon(Icons.videocam_outlined, color: AppColors.pinkAccent, size: 18),
            SizedBox(width: 6),
            Text('Videos', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
        ),
      ],
    );
  }
}
