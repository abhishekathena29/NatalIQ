import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:natal_iq/features/auth/models/onboarding_info.dart';

void main() {
  DateTime today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  test('due date derived from week round-trips to the same week', () {
    for (final week in [1, 12, 24, 40]) {
      final info = OnboardingInfo(name: 'A', pregnancyWeek: week, firstPregnancy: true);
      expect(info.currentWeek, week);
      expect(info.daysUntilDue, (40 - week) * 7);
    }
  });

  test('legacy doc without dueDate derives one from pregnancyWeek', () {
    final info = OnboardingInfo.fromJson({'name': 'A', 'pregnancyWeek': 20, 'firstPregnancy': false});
    expect(info.dueDate, OnboardingInfo.dueDateFromWeek(20));
    expect(info.currentWeek, 20);
  });

  test('week advances from a stored due date', () {
    final due = today().add(const Duration(days: 10 * 7));
    final info = OnboardingInfo.fromJson({'name': 'A', 'pregnancyWeek': 5, 'firstPregnancy': true, 'dueDate': OnboardingInfo.formatDate(due)});
    expect(info.currentWeek, 30);
    expect(info.progress, closeTo(210 / 280, 1e-9));
  });

  test('accepts Firestore Timestamp and tolerates garbage', () {
    final due = today().add(const Duration(days: 70));
    final fromTs = OnboardingInfo.fromJson({'dueDate': Timestamp.fromDate(due), 'pregnancyWeek': 1});
    expect(fromTs.dueDate, due);

    final junk = OnboardingInfo.fromJson({'name': 3, 'pregnancyWeek': 'x', 'firstPregnancy': 'yes', 'dueDate': 'nope'});
    expect(junk.name, '');
    expect(junk.currentWeek, inInclusiveRange(1, 42));

    expect(OnboardingInfo.tryFromJson({'communityGuidelinesAcceptedAt': 'x'}), isNull);
    expect(OnboardingInfo.tryFromJson(null), isNull);
  });

  test('currentWeek and progress are clamped', () {
    final overdue = OnboardingInfo(name: 'A', pregnancyWeek: 1, firstPregnancy: true, dueDate: today().subtract(const Duration(days: 30)));
    expect(overdue.currentWeek, 42);
    expect(overdue.progress, 1.0);
    final early = OnboardingInfo(name: 'A', pregnancyWeek: 1, firstPregnancy: true, dueDate: today().add(const Duration(days: 300)));
    expect(early.currentWeek, 1);
    expect(early.progress, 0.0);
  });
}
