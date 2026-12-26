import 'package:flutter_test/flutter_test.dart';
import 'package:swipeclean/core/utils/byte_formatter.dart';
import 'package:swipeclean/features/cleaning/models/cleaning_filter.dart';

void main() {
  group('ByteFormatter', () {
    test('formats zero and bytes', () {
      expect(ByteFormatter.format(0), '0 B');
      expect(ByteFormatter.format(512), '512 B');
    });

    test('formats kilobytes, megabytes, and gigabytes', () {
      expect(ByteFormatter.format(1024), '1.0 KB');
      expect(ByteFormatter.format(1024 * 1024 * 5), '5.0 MB');
      expect(ByteFormatter.format(1024 * 1024 * 1024 * 2), '2.0 GB');
    });
  });

  group('CleaningFilter', () {
    test('default filter has no active filters', () {
      const filter = CleaningFilter();
      expect(filter.hasActiveFilters, isFalse);
      expect(filter.sortOption, SortOption.newest);
    });

    test('copyWith updates dateFilter and marks active', () {
      const filter = CleaningFilter();
      final updated = filter.copyWith(dateFilter: DateFilter.last30Days);
      expect(updated.hasActiveFilters, isTrue);
      expect(updated.dateFilter, DateFilter.last30Days);
    });
  });
}
