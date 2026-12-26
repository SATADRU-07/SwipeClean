import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../app/router.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/permissions/media_permission_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/swipeclean_widgets.dart';
import '../../../data/database/app_database.dart';
import '../models/cleaning_filter.dart';

class CategoryDetailScreen extends ConsumerStatefulWidget {
  const CategoryDetailScreen({super.key, required this.mode});

  final String mode;

  @override
  ConsumerState<CategoryDetailScreen> createState() =>
      _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends ConsumerState<CategoryDetailScreen> {
  bool _loading = true;
  List<AssetEntity> _allAssets = const [];
  Map<String, int> _sizesById = const {};
  Map<String, MediaReviewRecord> _reviews = const {};
  CleaningFilter _filter = const CleaningFilter();

  bool _isScreenshot(AssetEntity asset, {String? albumName}) {
    final title = (asset.title ?? '').toLowerCase();
    final rel = (asset.relativePath ?? '').toLowerCase();
    final alb = (albumName ?? '').toLowerCase();
    return title.contains('screenshot') ||
        rel.contains('screenshot') ||
        alb.contains('screenshot');
  }

  bool _isDownload(AssetEntity asset, {String? albumName}) {
    final rel = (asset.relativePath ?? '').toLowerCase();
    final alb = (albumName ?? '').toLowerCase();
    return rel.contains('download') || alb.contains('download');
  }

  String get _title => switch (widget.mode) {
        'photos' => 'Photos',
        'videos' => 'Videos',
        'screenshots' => 'Screenshots',
        'large' => 'Large Files',
        'old' => 'Old Media',
        'downloads' => 'Downloads',
        _ => 'Media',
      };

  @override
  void initState() {
    super.initState();
    _loadMedia();
  }

  Future<void> _loadMedia() async {
    setState(() => _loading = true);
    final access = ref.read(mediaAccessStatusProvider);
    if (!access.hasAnyAccess) {
      setState(() {
        _loading = false;
        _allAssets = const [];
      });
      return;
    }

    final db = ref.read(appDatabaseProvider);
    final reviews = await db.getAllReviews();

    final requestType = switch (widget.mode) {
      'photos' || 'screenshots' => RequestType.image,
      'videos' => RequestType.video,
      _ => RequestType.common,
    };

    final paths = await PhotoManager.getAssetPathList(
      type: requestType,
      hasAll: true,
    );

    final collected = <AssetEntity>[];
    if (widget.mode == 'screenshots' || widget.mode == 'downloads') {
      for (final path in paths) {
        final count = await path.assetCountAsync;
        if (count == 0) continue;
        final list = await path.getAssetListRange(start: 0, end: count);
        for (final asset in list) {
          final match = widget.mode == 'screenshots'
              ? _isScreenshot(asset, albumName: path.name)
              : _isDownload(asset, albumName: path.name);
          if (match) collected.add(asset);
        }
      }
    } else if (paths.isNotEmpty) {
      final target = paths.firstWhere((p) => p.isAll, orElse: () => paths.first);
      final count = await target.assetCountAsync;
      if (count > 0) {
        collected.addAll(await target.getAssetListRange(start: 0, end: count));
      }
    }

    final seen = <String>{};
    var unique = collected.where((e) => seen.add(e.id)).toList();

    if (widget.mode == 'old') {
      final cutoff = DateTime.now().subtract(const Duration(days: 180));
      unique = unique.where((e) => e.createDateTime.isBefore(cutoff)).toList();
    }

    final sizes = <String, int>{};
    if (widget.mode == 'large') {
      const minBytes = 10 * 1024 * 1024;
      final largeOnly = <AssetEntity>[];
      for (final asset in unique) {
        final cached = reviews[asset.id]?.sizeBytes ?? 0;
        int len = cached;
        if (len == 0) {
          try {
            final f = await asset.file;
            if (f != null) len = await f.length();
          } catch (_) {
            len = 0;
          }
        }
        sizes[asset.id] = len;
        if (len >= minBytes) largeOnly.add(asset);
      }
      unique = largeOnly;
    }

    if (!mounted) return;
    setState(() {
      _allAssets = unique;
      _sizesById = sizes;
      _reviews = reviews;
      _loading = false;
    });
  }

  List<AssetEntity> _filteredAssets() {
    var list = _allAssets.toList();
    final now = DateTime.now();

    list = switch (_filter.dateFilter) {
      DateFilter.all => list,
      DateFilter.today => list
          .where((e) => now.difference(e.createDateTime).inHours <= 24)
          .toList(),
      DateFilter.last7Days => list
          .where((e) => now.difference(e.createDateTime).inDays <= 7)
          .toList(),
      DateFilter.last30Days => list
          .where((e) => now.difference(e.createDateTime).inDays <= 30)
          .toList(),
      DateFilter.olderThan6Months => list
          .where((e) => now.difference(e.createDateTime).inDays >= 180)
          .toList(),
      DateFilter.olderThan1Year => list
          .where((e) => now.difference(e.createDateTime).inDays >= 365)
          .toList(),
    };

    if (_filter.reviewStatus != ReviewStatusFilter.all) {
      list = list.where((e) {
        final r = _reviews[e.id];
        return switch (_filter.reviewStatus) {
          ReviewStatusFilter.unreviewed =>
            r == null || r.status == MediaReviewStatus.unreviewed,
          ReviewStatusFilter.kept => r?.status == MediaReviewStatus.kept,
          ReviewStatusFilter.favourited => r?.isFavourite == true,
          ReviewStatusFilter.queued => r?.status == MediaReviewStatus.queued,
          ReviewStatusFilter.skipped => r?.status == MediaReviewStatus.skipped,
          ReviewStatusFilter.all => true,
        };
      }).toList();
    }

    switch (_filter.sortOption) {
      case SortOption.newest:
        list.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
      case SortOption.oldest:
        list.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
      case SortOption.longestDuration:
        list.sort((a, b) => b.duration.compareTo(a.duration));
      case SortOption.shortestDuration:
        list.sort((a, b) => a.duration.compareTo(b.duration));
      case SortOption.largest:
        list.sort((a, b) =>
            (_sizesById[b.id] ?? 0).compareTo(_sizesById[a.id] ?? 0));
      case SortOption.smallest:
        list.sort((a, b) =>
            (_sizesById[a.id] ?? 0).compareTo(_sizesById[b.id] ?? 0));
    }

    return list;
  }

  void _openFilterSheet() {
    var temp = _filter;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.secondaryBackground,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Filter & Sort',
                            style: Theme.of(context).textTheme.titleLarge),
                        TextButton(
                          onPressed: () {
                            setSheetState(() => temp = const CleaningFilter());
                          },
                          child: const Text('Reset',
                              style: TextStyle(color: AppColors.textSecondary)),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Date', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: DateFilter.values.map((d) {
                        final selected = temp.dateFilter == d;
                        return ChoiceChip(
                          label: Text(d.label),
                          selected: selected,
                          selectedColor:
                              AppColors.primaryViolet.withValues(alpha: 0.35),
                          onSelected: (_) => setSheetState(
                              () => temp = temp.copyWith(dateFilter: d)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Review Status',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ReviewStatusFilter.values.map((s) {
                        final selected = temp.reviewStatus == s;
                        return ChoiceChip(
                          label: Text(s.label),
                          selected: selected,
                          selectedColor:
                              AppColors.primaryViolet.withValues(alpha: 0.35),
                          onSelected: (_) => setSheetState(
                              () => temp = temp.copyWith(reviewStatus: s)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text('Sort', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SortOption.values
                          .where((o) =>
                              widget.mode != 'photos' ||
                              (o != SortOption.longestDuration &&
                                  o != SortOption.shortestDuration))
                          .map((o) {
                        final selected = temp.sortOption == o;
                        return ChoiceChip(
                          label: Text(o.label),
                          selected: selected,
                          selectedColor:
                              AppColors.primaryViolet.withValues(alpha: 0.35),
                          onSelected: (_) => setSheetState(
                              () => temp = temp.copyWith(sortOption: o)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    GradientButton(
                      label: 'Apply Filters',
                      onPressed: () {
                        setState(() => _filter = temp);
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredAssets();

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
            Text(_title, style: const TextStyle(fontSize: 18)),
            if (!_loading)
              Text(
                '${filtered.length} matching item${filtered.length == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.tune_rounded,
              color: _filter.hasActiveFilters
                  ? AppColors.secondaryPurple
                  : AppColors.textPrimary,
            ),
            tooltip: 'Filter & Sort',
            onPressed: _openFilterSheet,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          gradient: AppColors.backgroundGlow,
        ),
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primaryViolet),
              )
            : Column(
                children: [
                  if (_filter.hasActiveFilters)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: 4,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _filter = const CleaningFilter()),
                          icon: const Icon(Icons.clear_rounded, size: 16),
                          label: const Text('Clear active filters'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.secondaryPurple,
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.xxl),
                              child: SwipeCleanCard(
                                child: Text(
                                  'No matching $_title found.',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        : GridView.builder(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: filtered.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 6,
                              mainAxisSpacing: 6,
                            ),
                            itemBuilder: (context, index) {
                              final asset = filtered[index];
                              return _AssetThumbTile(
                                asset: asset,
                                review: _reviews[asset.id],
                              );
                            },
                          ),
                  ),
                  if (filtered.isNotEmpty)
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: GradientButton(
                          label: 'Start Reviewing (${filtered.length})',
                          onPressed: () => context.push(
                            '${AppRoutes.swipe}?mode=${widget.mode}'
                            '&dateFilter=${_filter.dateFilter.name}'
                            '&sortOption=${_filter.sortOption.name}',
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _AssetThumbTile extends StatelessWidget {
  const _AssetThumbTile({required this.asset, this.review});

  final AssetEntity asset;
  final MediaReviewRecord? review;

  @override
  Widget build(BuildContext context) {
    final badgeColor = switch (review?.status) {
      MediaReviewStatus.kept => AppColors.success,
      MediaReviewStatus.queued => AppColors.delete,
      MediaReviewStatus.skipped => AppColors.warning,
      _ => null,
    };

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FutureBuilder<Uint8List?>(
            future: asset.thumbnailDataWithSize(const ThumbnailSize(240, 240)),
            builder: (context, snapshot) {
              final bytes = snapshot.data;
              if (bytes == null) {
                return Container(color: AppColors.cardBackground);
              }
              return Image.memory(bytes, fit: BoxFit.cover);
            },
          ),
          if (asset.type == AssetType.video)
            Positioned(
              bottom: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 14,
                ),
              ),
            ),
          if (badgeColor != null)
            Positioned(
              top: 4,
              left: 4,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
