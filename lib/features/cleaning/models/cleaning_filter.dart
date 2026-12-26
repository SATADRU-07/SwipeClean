enum SortOption {
  newest('Newest first'),
  oldest('Oldest first'),
  largest('Largest first'),
  smallest('Smallest first'),
  longestDuration('Longest duration'),
  shortestDuration('Shortest duration');

  const SortOption(this.label);
  final String label;
}

enum DateFilter {
  all('All dates'),
  today('Today'),
  last7Days('Last 7 days'),
  last30Days('Last 30 days'),
  olderThan6Months('Older than 6 months'),
  olderThan1Year('Older than 1 year');

  const DateFilter(this.label);
  final String label;
}

enum ReviewStatusFilter {
  all('All'),
  unreviewed('Unreviewed'),
  kept('Kept'),
  favourited('Favourited'),
  queued('Queued for deletion'),
  skipped('Skipped');

  const ReviewStatusFilter(this.label);
  final String label;
}

class CleaningFilter {
  const CleaningFilter({
    this.dateFilter = DateFilter.all,
    this.reviewStatus = ReviewStatusFilter.all,
    this.sortOption = SortOption.newest,
    this.minSizeMb = 0,
  });

  final DateFilter dateFilter;
  final ReviewStatusFilter reviewStatus;
  final SortOption sortOption;
  final int minSizeMb;

  bool get hasActiveFilters =>
      dateFilter != DateFilter.all ||
      reviewStatus != ReviewStatusFilter.all ||
      minSizeMb > 0;

  CleaningFilter copyWith({
    DateFilter? dateFilter,
    ReviewStatusFilter? reviewStatus,
    SortOption? sortOption,
    int? minSizeMb,
  }) {
    return CleaningFilter(
      dateFilter: dateFilter ?? this.dateFilter,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      sortOption: sortOption ?? this.sortOption,
      minSizeMb: minSizeMb ?? this.minSizeMb,
    );
  }
}
