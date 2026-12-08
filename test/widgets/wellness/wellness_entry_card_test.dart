import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';
import 'package:fetal_monitoring_app_new/widgets/wellness/wellness_entry_card.dart';

WellnessEntry createEntry({
  String? pregnancyId,
}) {
  return WellnessEntry.create(
    pregnancyId: pregnancyId,
    entryDate: DateTime(2026, 12, 1),
  );
}

Future<void> pumpEntry(
  WidgetTester tester, {
  required WellnessEntry entry,
  String? pregnancyName,
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: WellnessEntryCard(
            entry: entry,
            pregnancyName: pregnancyName,
            onTap: onTap ?? () {},
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('WellnessEntryCard', () {
    testWidgets('Displays a standalone journal entry', (tester) async {
      final entry = createEntry().copyWith(
        journalEntry: 'A fictional journal entry.',
      );

      await pumpEntry(
        tester,
        entry: entry,
      );

      expect(
        find.text('Personal journal'),
        findsOneWidget,
      );

      expect(
        find.text('📖 Personal journal'),
        findsOneWidget,
      );

      expect(
        find.text('A fictional journal entry.'),
        findsOneWidget,
      );

      expect(
        find.text('General wellness'),
        findsOneWidget,
      );
    });

    testWidgets('Displays multiple completed categories', (tester) async {
      final entry = createEntry().copyWith(
        mood: 4,
        sleepHours: 7.5,
        waterIntakeMl: 500,
      );

      await pumpEntry(
        tester,
        entry: entry,
      );

      expect(
        find.text('Wellness check-in'),
        findsOneWidget,
      );

      expect(
        find.text('💜 Emotional wellness'),
        findsOneWidget,
      );

      expect(
        find.text('🌙 Sleep & rest'),
        findsOneWidget,
      );

      expect(
        find.text('💧 Nutrition & hydration'),
        findsOneWidget,
      );

      expect(
        find.text('📖 Personal journal'),
        findsNothing,
      );

      expect(
        find.textContaining('Mood: Good'),
        findsOneWidget,
      );

      expect(
        find.textContaining('Sleep: 7.5 hours'),
        findsOneWidget,
      );
    });

    testWidgets('Displays the reported date and creation time', (tester) async {
      final entry = createEntry().copyWith(
        mood: 3,
      );

      await pumpEntry(
        tester,
        entry: entry,
      );

      expect(
        find.text(
          DateFormat.yMMMd().format(
            DateTime.parse(entry.calendarDate),
          ),
        ),
        findsOneWidget,
      );

      expect(
        find.text(
          'Created ${DateFormat.jm().format(entry.createdAt.toLocal())}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Displays a named pregnancy association', (tester) async {
      final entry = createEntry(
        pregnancyId: 'fictional-pregnancy-001',
      ).copyWith(
        mood: 4,
      );

      await pumpEntry(
        tester,
        entry: entry,
        pregnancyName: 'Test Pregnancy',
      );

      expect(
        find.text('Test Pregnancy'),
        findsOneWidget,
      );

      expect(
        find.text('General wellness'),
        findsNothing,
      );
    });

    testWidgets('Supports historical pregnancy labels', (tester) async {
      final entry = createEntry(
        pregnancyId: 'fictional-pregnancy-002',
      ).copyWith(
        journalEntry: 'A fictional historical memory.',
      );

      await pumpEntry(
        tester,
        entry: entry,
        pregnancyName: 'Previous Pregnancy · History',
      );

      expect(
        find.text('Previous Pregnancy · History'),
        findsOneWidget,
      );
    });

    testWidgets('Displays a fallback pregnancy label', (tester) async {
      final entry = createEntry(
        pregnancyId: 'fictional-pregnancy-003',
      ).copyWith(
        mood: 3,
      );

      await pumpEntry(
        tester,
        entry: entry,
      );

      expect(
        find.text('Associated pregnancy'),
        findsOneWidget,
      );
    });

    testWidgets('Distinguishes no symptoms from unanswered symptoms',
        (tester) async {
      final noSymptoms = createEntry().copyWith(
        symptoms: [],
        symptomsReported: true,
      );

      await pumpEntry(
        tester,
        entry: noSymptoms,
      );

      expect(
        find.text('No symptoms reported'),
        findsOneWidget,
      );

      final unanswered = createEntry().copyWith(
        journalEntry: 'Fictional entry.',
      );

      await pumpEntry(
        tester,
        entry: unanswered,
      );

      expect(
        find.text('No symptoms reported'),
        findsNothing,
      );
    });

    testWidgets('Tapping an entry triggers its callback', (tester) async {
      bool opened = false;

      final entry = createEntry().copyWith(
        journalEntry: 'Test navigation.',
      );

      await pumpEntry(
        tester,
        entry: entry,
        onTap: () => opened = true,
      );

      await tester.tap(
        find.text('Personal journal'),
      );

      await tester.pumpAndSettle();

      expect(opened, isTrue);
    });
  });
}
