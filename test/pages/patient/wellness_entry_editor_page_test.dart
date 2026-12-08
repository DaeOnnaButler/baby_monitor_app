import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'package:fetal_monitoring_app_new/models/wellness_category.dart';
import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';
import 'package:fetal_monitoring_app_new/pages/patient/wellness_entry_editor_page.dart';
import 'package:fetal_monitoring_app_new/services/pregnancy_storage_service.dart';
import 'package:fetal_monitoring_app_new/services/wellness_storage_service.dart';
import 'package:fetal_monitoring_app_new/widgets/wellness/wellness_rating_input.dart';

void main() {
  late Directory directory;
  late PregnancyStorageService pregnancyStorage;
  late WellnessStorageService storage;

  WellnessEntry? returnedEntry;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp(
      'soundscope_editor_test_',
    );

    pregnancyStorage = PregnancyStorageService.forTesting(directory);

    storage = WellnessStorageService.forTesting(
      appDirectory: directory,
      pregnancyStorage: pregnancyStorage,
    );

    await pregnancyStorage.loadPregnancies();
    await storage.loadEntries();

    returnedEntry = null;
  });

  tearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  Future<void> tapVisible(
    WidgetTester tester,
    Finder finder,
  ) async {
    expect(finder, findsOneWidget);

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder field(String label) {
    return find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
      description: 'Text field: $label',
    );
  }

  Future<void> enterText(
    WidgetTester tester,
    String label,
    String value,
  ) async {
    final finder = field(label);

    expect(finder, findsOneWidget);

    await tester.ensureVisible(finder);
    await tester.enterText(finder, value);
    await tester.pumpAndSettle();
  }

  Finder rating(String title) {
    return find.byWidgetPredicate(
      (widget) => widget is WellnessRatingInput && widget.title == title,
      description: 'Rating: $title',
    );
  }

  Future<void> selectRating(
    WidgetTester tester,
    String title,
    String label,
  ) async {
    final finder = find.descendant(
      of: rating(title),
      matching: find.text(label),
    );

    await tapVisible(tester, finder);
  }

  Future<void> openEditor(
    WidgetTester tester, {
    WellnessEntry? existingEntry,
    DateTime? initialDate,
    String? initialPregnancyId,
    WellnessCategory? initialCategory,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: Center(
                child: FilledButton(
                  onPressed: () async {
                    returnedEntry =
                        await Navigator.of(context).push<WellnessEntry>(
                      MaterialPageRoute(
                        builder: (_) => WellnessEntryEditorPage(
                          existingEntry: existingEntry,
                          initialDate: initialDate,
                          initialPregnancyId: initialPregnancyId,
                          initialCategory: initialCategory,
                          storageService: storage,
                          pregnancyStorageService: pregnancyStorage,
                        ),
                      ),
                    );
                  },
                  child: const Text('Open editor'),
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      await tester.tap(find.text('Open editor'));
      await tester.pump();

      final deadline = DateTime.now().add(
        const Duration(seconds: 5),
      );

      while (DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(
          const Duration(milliseconds: 20),
        );

        await tester.pump();

        final editorLoaded = find.text('Entry date').evaluate().isNotEmpty;

        final loadingFailed = find
            .text('Unable to load pregnancy information.')
            .evaluate()
            .isNotEmpty;

        if (editorLoaded || loadingFailed) {
          break;
        }
      }
    });

    expect(
      find.text('Entry date'),
      findsOneWidget,
      reason: 'The editor must finish loading pregnancy information.',
    );

    await tester.pumpAndSettle();

    expect(
      find.byType(WellnessEntryEditorPage),
      findsOneWidget,
    );
  }

  Future<void> openReview(
    WidgetTester tester,
  ) async {
    await tapVisible(
      tester,
      find.text('Finish check-in early'),
    );

    expect(
      find.text('Review your check-in'),
      findsOneWidget,
    );
  }

  Future<void> saveFromReview(
    WidgetTester tester, {
    bool editing = false,
  }) async {
    final finder = find.text(
      editing ? 'Save changes' : 'Save wellness entry',
    );

    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();

    // Persistent file operations require real asynchronous
    // execution rather than only Flutter's simulated clock.
    await tester.runAsync(() async {
      await tester.tap(finder);
      await tester.pump();

      final deadline = DateTime.now().add(
        const Duration(seconds: 5),
      );

      while (find.text('Saving...').evaluate().isNotEmpty &&
          DateTime.now().isBefore(deadline)) {
        await Future<void>.delayed(
          const Duration(milliseconds: 20),
        );

        await tester.pump();
      }
    });

    await tester.pumpAndSettle();
  }

  group('WellnessEntryEditorPage initialization', () {
    testWidgets(
      'New check-in starts without default answers',
      (tester) async {
        await openEditor(tester);

        expect(
          find.text('Wellness check-in'),
          findsOneWidget,
        );

        expect(
          find.text('Section 1 of 7'),
          findsOneWidget,
        );

        expect(
          find.text('0 answered'),
          findsOneWidget,
        );

        final inputs = tester.widgetList<WellnessRatingInput>(
          find.byType(WellnessRatingInput),
        );

        expect(inputs.length, 3);
        expect(
          inputs.every((input) => input.value == null),
          isTrue,
        );
      },
    );

    testWidgets(
      'New entry defaults to general wellness',
      (tester) async {
        await openEditor(tester);

        expect(
          find.text('General wellness'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Respects the initial calendar date',
      (tester) async {
        final date = DateTime(2026, 12, 1);

        await openEditor(
          tester,
          initialDate: date,
        );

        expect(
          find.text(DateFormat.yMMMMd().format(date)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Respects the initial wellness category',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.journal,
        );

        expect(
          find.text('Section 6 of 7'),
          findsOneWidget,
        );

        expect(
          field('Personal journal'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Existing entry restores its original answers',
      (tester) async {
        final existing = WellnessEntry.create().copyWith(
          mood: 4,
          stress: 2,
          anxiety: 1,
        );

        await openEditor(
          tester,
          existingEntry: existing,
        );

        expect(
          find.text('Edit wellness entry'),
          findsOneWidget,
        );

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How is your mood?'),
              )
              .value,
          4,
        );

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How stressed do you feel?'),
              )
              .value,
          2,
        );

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How anxious do you feel?'),
              )
              .value,
          1,
        );
      },
    );
  });

  group('WellnessEntryEditorPage navigation', () {
    testWidgets(
      'Next advances to the following category',
      (tester) async {
        await openEditor(tester);

        await tapVisible(tester, find.text('Next'));

        expect(
          find.text('Section 2 of 7'),
          findsOneWidget,
        );

        expect(field('Hours slept'), findsOneWidget);
      },
    );

    testWidgets(
      'Back returns to the previous category',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.sleep,
        );

        await tapVisible(tester, find.text('Back'));

        expect(
          find.text('Section 1 of 7'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Skip leaves optional questions unanswered',
      (tester) async {
        await openEditor(tester);

        await tapVisible(tester, find.text('Skip'));

        expect(
          find.text('Section 2 of 7'),
          findsOneWidget,
        );

        expect(
          find.text('0 answered'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Answers survive navigation between sections',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await tapVisible(tester, find.text('Next'));
        await tapVisible(tester, find.text('Back'));

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How is your mood?'),
              )
              .value,
          4,
        );
      },
    );

    testWidgets(
      'Skipping a section preserves existing answers',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await tapVisible(tester, find.text('Skip'));
        await tapVisible(tester, find.text('Back'));

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How is your mood?'),
              )
              .value,
          4,
        );
      },
    );

    testWidgets(
      'Finish early opens the review screen',
      (tester) async {
        await openEditor(tester);

        await openReview(tester);

        expect(
          find.text('You answered 0 of 7 categories.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Review allows returning to a specific category',
      (tester) async {
        await openEditor(tester);
        await openReview(tester);

        await tapVisible(
          tester,
          find.text('Personal journal'),
        );

        expect(
          find.text('Section 6 of 7'),
          findsOneWidget,
        );

        expect(
          field('Personal journal'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Text answers update the category counter live',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.journal,
        );

        await enterText(
          tester,
          'Personal journal',
          'Fictional journal entry.',
        );

        expect(
          find.text('1 answered'),
          findsOneWidget,
        );

        await enterText(
          tester,
          'Personal journal',
          '',
        );

        expect(
          find.text('0 answered'),
          findsOneWidget,
        );

        await enterText(
          tester,
          'Personal journal',
          'Another fictional answer.',
        );

        expect(
          find.text('1 answered'),
          findsOneWidget,
        );
      },
    );
  });

  group('WellnessEntryEditorPage validation', () {
    testWidgets(
      'Rejects sleep duration above 24 hours',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.sleep,
        );

        await enterText(
          tester,
          'Hours slept',
          '25',
        );

        await tapVisible(tester, find.text('Next'));

        expect(
          find.text('Section 2 of 7'),
          findsOneWidget,
        );

        expect(
          find.textContaining(
            'Enter a number between 0 and 24',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Rejects activity above 1440 minutes',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.physical,
        );

        await enterText(
          tester,
          'Activity minutes',
          '1441',
        );

        await tapVisible(tester, find.text('Next'));

        expect(
          find.text('Section 3 of 7'),
          findsOneWidget,
        );

        expect(
          find.textContaining(
            'Enter a number between 0 and 1440',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Rejects fractional activity minutes',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.physical,
        );

        await enterText(
          tester,
          'Activity minutes',
          '30.5',
        );

        await tapVisible(tester, find.text('Next'));

        expect(
          find.text('Enter a whole number.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Rejects negative water intake',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.nutrition,
        );

        await enterText(
          tester,
          'Water intake (mL)',
          '-100',
        );

        await tapVisible(tester, find.text('Next'));

        expect(
          find.text('Section 4 of 7'),
          findsOneWidget,
        );

        expect(
          find.textContaining(
            'Enter a number between 0 and',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Empty entries cannot be saved',
      (tester) async {
        await openEditor(tester);
        await openReview(tester);

        final buttonFinder = find.ancestor(
          of: find.text('Save wellness entry'),
          matching: find.byWidgetPredicate(
            (widget) => widget is FilledButton,
          ),
        );

        expect(buttonFinder, findsOneWidget);

        final button = tester.widget<FilledButton>(
          buttonFinder,
        );

        expect(button.onPressed, isNull);
        expect(storage.totalEntries, 0);
      },
    );
  });

  group('WellnessEntryEditorPage user protection', () {
    testWidgets(
      'No symptoms is different from unanswered',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.physical,
        );

        final finder = find.widgetWithText(
          ChoiceChip,
          'No symptoms',
        );

        expect(
          tester.widget<ChoiceChip>(finder).selected,
          isFalse,
        );

        await tapVisible(tester, finder);

        expect(
          find.text('No symptoms reported'),
          findsOneWidget,
        );

        expect(
          tester.widget<ChoiceChip>(finder).selected,
          isTrue,
        );

        await tapVisible(tester, finder);

        expect(
          tester.widget<ChoiceChip>(finder).selected,
          isFalse,
        );

        expect(
          find.text('No symptoms reported'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'Multiple symptoms can be selected',
      (tester) async {
        await openEditor(
          tester,
          initialCategory: WellnessCategory.physical,
        );

        await tapVisible(
          tester,
          find.widgetWithText(FilterChip, 'Nausea'),
        );

        await tapVisible(
          tester,
          find.widgetWithText(FilterChip, 'Fatigue'),
        );

        expect(
          find.text('2 selected'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Closing a dirty editor requests confirmation',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await tester.tap(
          find.byTooltip('Close check-in'),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('Discard unsaved changes?'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Keep editing preserves unsaved answers',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await tester.tap(
          find.byTooltip('Close check-in'),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();

        expect(
          find.byType(WellnessEntryEditorPage),
          findsOneWidget,
        );

        expect(
          tester
              .widget<WellnessRatingInput>(
                rating('How is your mood?'),
              )
              .value,
          4,
        );
      },
    );

    testWidgets(
      'Discard exits without creating an entry',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await tester.tap(
          find.byTooltip('Close check-in'),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();

        expect(
          find.byType(WellnessEntryEditorPage),
          findsNothing,
        );

        expect(storage.totalEntries, 0);
        expect(returnedEntry, isNull);
      },
    );
  });

  group('WellnessEntryEditorPage persistence', () {
    testWidgets(
      'Saves a general wellness entry',
      (tester) async {
        await openEditor(tester);

        await selectRating(
          tester,
          'How is your mood?',
          'Good',
        );

        await openReview(tester);
        await saveFromReview(tester);

        expect(storage.totalEntries, 1);
        expect(storage.entries.single.mood, 4);
        expect(
          storage.entries.single.pregnancyId,
          isNull,
        );

        expect(returnedEntry, isNotNull);
        expect(
          returnedEntry!.id,
          storage.entries.single.id,
        );
      },
    );

    testWidgets(
      'Saves an entry associated with a pregnancy',
      (tester) async {
        final pregnancy = await tester.runAsync(
          () => pregnancyStorage.createPregnancy(
            name: 'Fictional pregnancy',
            expectedBabyCount: 1,
          ),
        );

        await openEditor(
          tester,
          initialPregnancyId: pregnancy!.id,
          initialCategory: WellnessCategory.journal,
        );

        await enterText(
          tester,
          'Personal journal',
          'Fictional pregnancy journal.',
        );

        await openReview(tester);
        await saveFromReview(tester);

        expect(storage.totalEntries, 1);
        expect(
          storage.entries.single.pregnancyId,
          pregnancy.id,
        );
      },
    );

    testWidgets(
      'Editing preserves the original entry identity',
      (tester) async {
        final original = await tester.runAsync(
          () => storage.saveEntry(
            WellnessEntry.create().copyWith(
              journalEntry: 'Original fictional entry.',
            ),
          ),
        );

        await openEditor(
          tester,
          existingEntry: original!,
          initialCategory: WellnessCategory.journal,
        );

        await enterText(
          tester,
          'Personal journal',
          'Updated fictional entry.',
        );

        await openReview(tester);

        await saveFromReview(
          tester,
          editing: true,
        );

        expect(storage.totalEntries, 1);

        final updated = storage.entries.single;

        expect(updated.id, original.id);
        expect(updated.createdAt, original.createdAt);

        expect(
          updated.journalEntry,
          'Updated fictional entry.',
        );

        expect(
          updated.updatedAt.isAfter(original.updatedAt),
          isTrue,
        );
      },
    );

    testWidgets(
      'Failed save preserves the entered answers',
      (tester) async {
        await openEditor(
          tester,
          initialPregnancyId: 'missing-pregnancy',
          initialCategory: WellnessCategory.journal,
        );

        await enterText(
          tester,
          'Personal journal',
          'Keep this fictional answer.',
        );

        await openReview(tester);
        await saveFromReview(tester);

        expect(storage.totalEntries, 0);

        expect(
          find.textContaining(
            'Unable to save this entry.',
          ),
          findsOneWidget,
        );

        await tapVisible(
          tester,
          find.text('Personal journal'),
        );

        final journalField = tester.widget<TextField>(
          field('Personal journal'),
        );

        expect(
          journalField.controller!.text,
          'Keep this fictional answer.',
        );
      },
    );
  });
}
