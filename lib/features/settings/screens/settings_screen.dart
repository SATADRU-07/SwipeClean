import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app.dart';
import '../../../app/app_config.dart';
import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/services/preferences_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../../../data/database/app_database.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  Future<void> _setTheme(ThemeMode mode) async {
    final key = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await ref.read(preferencesServiceProvider).setThemeMode(key);
    ref.read(themeModeProvider.notifier).state = mode;
  }

  Future<void> _confirmClearReviewHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondaryBackground,
        title: const Text('Clear Review History?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'This removes local review records (kept/skipped/favourited/queued) from SwipeClean. '
          'Original photos and videos on your device are NOT deleted.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.delete),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final db = await ref.read(appDatabaseProvider).database;
    await db.delete('media_reviews');
    ref.invalidate(deletionQueueProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Local review history cleared.')),
      );
    }
  }

  void _showPrivacyDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.secondaryBackground,
        title: const Text('Privacy & Local Data',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          '• All gallery scanning, duplicate hashing and review states run locally on your device.\n'
          '• SwipeClean has no user accounts, login, or cloud uploads.\n'
          '• Media access is controlled by Android permissions (including selected-media access on Android 14+).\n'
          '• Deletion always uses Android system approval dialogs. Cloud-synced deletions may affect other devices.',
          style: TextStyle(color: AppColors.textSecondary, height: 1.45),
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
    final prefs = ref.watch(preferencesServiceProvider);
    final currentTheme = ref.watch(themeModeProvider);
    final accessStatus = ref.watch(mediaAccessStatusProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Settings'),
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _SectionLabel('Appearance'),
            SwipeCleanCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('System')),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                    ],
                    selected: {currentTheme},
                    onSelectionChanged: (set) => _setTheme(set.first),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionLabel('Cleaning Preferences'),
            SwipeCleanCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Haptic Feedback'),
                    subtitle: const Text('Vibrate on swipe actions'),
                    value: prefs.hapticsEnabled,
                    onChanged: (value) async {
                      await prefs.setHapticsEnabled(value);
                      setState(() {});
                    },
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Swipe Sensitivity'),
                    subtitle: Text(
                      prefs.swipeSensitivity.toUpperCase(),
                      style: const TextStyle(color: AppColors.primaryViolet),
                    ),
                    trailing: DropdownButton<String>(
                      value: prefs.swipeSensitivity,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'low', child: Text('Low')),
                        DropdownMenuItem(value: 'medium', child: Text('Medium')),
                        DropdownMenuItem(value: 'high', child: Text('High')),
                      ],
                      onChanged: (val) async {
                        if (val == null) return;
                        await prefs.setSwipeSensitivity(val);
                        setState(() {});
                      },
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.folder_off_outlined,
                        color: AppColors.primaryViolet),
                    title: const Text('Excluded Albums'),
                    subtitle: const Text('Manage albums hidden from Quick Clean'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push(AppRoutes.albums),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionLabel('Gallery Access'),
            SwipeCleanCard(
              onTap: () =>
                  ref.read(mediaPermissionServiceProvider).openAppSettings(),
              child: Row(
                children: [
                  const IconContainer(
                    icon: Icons.perm_media_outlined,
                    color: AppColors.primaryViolet,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Manage Media Permissions',
                            style: Theme.of(context).textTheme.titleMedium),
                        Text(
                          'Current status: ${accessStatus.name}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppColors.textSecondary),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionLabel('Privacy & Data'),
            SwipeCleanCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline_rounded,
                        color: AppColors.success),
                    title: const Text('Privacy Information'),
                    subtitle: const Text('On-device processing & permissions'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: _showPrivacyDialog,
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.cleaning_services_outlined,
                        color: AppColors.warning),
                    title: const Text('Clear Review History'),
                    subtitle: const Text('Does not delete original media'),
                    onTap: _confirmClearReviewHistory,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _SectionLabel('About'),
            SwipeCleanCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(AppConfig.appName),
                    subtitle: const Text(
                      'Version ${AppConfig.version} • ${AppConfig.packageId}',
                    ),
                  ),
                  const Divider(color: AppColors.border, height: 1),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Open-Source Licences'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: AppConfig.appName,
                      applicationVersion: AppConfig.version,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm, left: 4),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
