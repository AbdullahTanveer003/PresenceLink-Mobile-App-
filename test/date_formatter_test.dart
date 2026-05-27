import 'package:flutter_test/flutter_test.dart';
import 'package:presence_link/core/utils/date_formatter.dart';

void main() {
  group('DateFormatter Tests', () {
    test('formatLastActive yields Active Now when timestamp is fresh', () {
      final now = DateTime.now().toUtc();
      final result = DateFormatter.formatLastActive(now);
      expect(result, equals('Active now'));
    });

    test('formatLastActive yields relative minutes when short time has elapsed', () {
      final fiveMinsAgo = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      final result = DateFormatter.formatLastActive(fiveMinsAgo);
      expect(result, equals('Active 5 mins ago'));
    });

    test('formatLastActive yields relative hours when short hours have elapsed', () {
      final twoHoursAgo = DateTime.now().toUtc().subtract(const Duration(hours: 2));
      final result = DateFormatter.formatLastActive(twoHoursAgo);
      expect(result, equals('Active 2 hours ago'));
    });
  });
}
