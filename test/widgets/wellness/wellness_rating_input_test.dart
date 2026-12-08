import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/widgets/wellness/wellness_rating_input.dart';

const labels = [
  'Very low',
  'Low',
  'Okay',
  'Good',
  'Very good',
];

Future<void> pumpRating(
  WidgetTester tester, {
  int? initialValue,
  bool enabled = true,
  ValueChanged<int?>? onChanged,
}) async {
  int? value = initialValue;

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) {
            return WellnessRatingInput(
              title: 'Mood',
              description: 'How are you feeling?',
              value: value,
              labels: labels,
              enabled: enabled,
              onChanged: (newValue) {
                setState(() {
                  value = newValue;
                });

                onChanged?.call(newValue);
              },
            );
          },
        ),
      ),
    ),
  );
}

void main() {
  group('WellnessRatingInput', () {
    testWidgets('Displays title and description', (tester) async {
      await pumpRating(tester);

      expect(find.text('Mood'), findsOneWidget);
      expect(
        find.text('How are you feeling?'),
        findsOneWidget,
      );
    });

    testWidgets('Displays all five rating options', (tester) async {
      await pumpRating(tester);

      expect(find.byType(ChoiceChip), findsNWidgets(5));

      for (final label in labels) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('Starts unanswered without a default rating', (tester) async {
      await pumpRating(tester);

      expect(find.text('Not answered'), findsOneWidget);
      expect(find.text('Clear'), findsNothing);

      final chips = tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      );

      expect(
        chips.every((chip) => !chip.selected),
        isTrue,
      );
    });

    testWidgets('Displays an existing rating', (tester) async {
      await pumpRating(
        tester,
        initialValue: 4,
      );

      expect(find.text('Selected: Good'), findsOneWidget);

      final chips = tester
          .widgetList<ChoiceChip>(
            find.byType(ChoiceChip),
          )
          .toList();

      expect(chips[3].selected, isTrue);
      expect(
        chips.where((chip) => chip.selected).length,
        1,
      );
    });

    testWidgets('Selecting a rating updates the value', (tester) async {
      int? received;

      await pumpRating(
        tester,
        onChanged: (value) => received = value,
      );

      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();

      expect(received, 4);
      expect(find.text('Selected: Good'), findsOneWidget);
    });

    testWidgets('Selecting another rating replaces the old rating',
        (tester) async {
      await pumpRating(
        tester,
        initialValue: 2,
      );

      await tester.tap(find.text('Very good'));
      await tester.pumpAndSettle();

      expect(
        find.text('Selected: Very good'),
        findsOneWidget,
      );

      final chips = tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      );

      expect(
        chips.where((chip) => chip.selected).length,
        1,
      );
    });

    testWidgets('Tapping the selected rating clears it', (tester) async {
      await pumpRating(
        tester,
        initialValue: 3,
      );

      await tester.tap(find.text('Okay'));
      await tester.pumpAndSettle();

      expect(find.text('Not answered'), findsOneWidget);
      expect(find.text('Clear'), findsNothing);
    });

    testWidgets('Clear button restores unanswered state', (tester) async {
      int? received = 4;

      await pumpRating(
        tester,
        initialValue: 4,
        onChanged: (value) => received = value,
      );

      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(received, isNull);
      expect(find.text('Not answered'), findsOneWidget);
    });

    testWidgets('Disabled input prevents changes', (tester) async {
      int callbackCount = 0;

      await pumpRating(
        tester,
        initialValue: 3,
        enabled: false,
        onChanged: (_) => callbackCount++,
      );

      final chips = tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      );

      expect(
        chips.every((chip) => chip.onSelected == null),
        isTrue,
      );

      final clearButton = tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Clear'),
      );

      expect(clearButton.onPressed, isNull);

      await tester.tap(find.text('Good'));
      await tester.pumpAndSettle();

      expect(callbackCount, 0);
      expect(find.text('Selected: Okay'), findsOneWidget);
    });
  });
}
