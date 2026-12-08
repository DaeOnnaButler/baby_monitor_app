import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

import 'package:fetal_monitoring_app_new/models/wellness_entry.dart';
import 'package:fetal_monitoring_app_new/widgets/wellness/wellness_calendar_strip.dart';

DateTime addDays(DateTime date, int days) {
  return DateTime(
    date.year,
    date.month,
    date.day + days,
  );
}

DateTime today() {
  return DateUtils.dateOnly(DateTime.now());
}

Finder findCalendarButton(String tooltip) {
  return find.byWidgetPredicate(
    (widget) => widget is IconButton && widget.tooltip == tooltip,
    description: 'Calendar button: $tooltip',
  );
}

Future<void> pumpCalendar(
  WidgetTester tester, {
  required DateTime initialDate,
  Set<String> loggedDates = const {},
  ValueChanged<DateTime>? onSelected,
}) async {
  DateTime selectedDate = initialDate;

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) {
            return WellnessCalendarStrip(
              selectedDate: selectedDate,
              loggedDates: loggedDates,
              onDateSelected: (date) {
                setState(() {
                  selectedDate = date;
                });

                onSelected?.call(date);
              },
            );
          },
        ),
      ),
    ),
  );
}

void main() {
  group('WellnessCalendarStrip', () {
    testWidgets(
      'Displays the selected month and date',
      (tester) async {
        final date = today();

        await pumpCalendar(
          tester,
          initialDate: date,
        );

        expect(
          find.text(DateFormat.yMMMM().format(date)),
          findsOneWidget,
        );

        expect(
          find.text(DateFormat.MMMMEEEEd().format(date)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Displays all seven weekdays',
      (tester) async {
        final date = today();

        await pumpCalendar(
          tester,
          initialDate: date,
        );

        final monday = addDays(
          date,
          -(date.weekday - 1),
        );

        for (int i = 0; i < 7; i++) {
          final day = addDays(monday, i);

          expect(
            find.text(DateFormat.E().format(day)),
            findsOneWidget,
          );
        }
      },
    );

    testWidgets(
      'Previous week changes the selected date',
      (tester) async {
        final date = today();
        DateTime? received;

        await pumpCalendar(
          tester,
          initialDate: date,
          onSelected: (value) => received = value,
        );

        await tester.tap(
          findCalendarButton('Previous week'),
        );

        await tester.pumpAndSettle();

        expect(received, addDays(date, -7));
      },
    );

    testWidgets(
      'Next week returns to the current week',
      (tester) async {
        final date = today();
        DateTime? received;

        await pumpCalendar(
          tester,
          initialDate: addDays(date, -7),
          onSelected: (value) => received = value,
        );

        await tester.tap(
          findCalendarButton('Next week'),
        );

        await tester.pumpAndSettle();

        expect(received, date);
      },
    );

    testWidgets(
      'Next week is disabled in the current week',
      (tester) async {
        int callbackCount = 0;

        await pumpCalendar(
          tester,
          initialDate: today(),
          onSelected: (_) => callbackCount++,
        );

        final finder = findCalendarButton('Next week');

        expect(finder, findsOneWidget);

        final button = tester.widget<IconButton>(
          finder,
        );

        expect(button.onPressed, isNull);

        await tester.tap(finder);
        await tester.pumpAndSettle();

        expect(callbackCount, 0);
      },
    );

    testWidgets(
      'Today button returns to the current date',
      (tester) async {
        DateTime? received;

        await pumpCalendar(
          tester,
          initialDate: addDays(today(), -21),
          onSelected: (value) => received = value,
        );

        await tester.tap(find.text('Today'));
        await tester.pumpAndSettle();

        expect(received, today());
      },
    );

    testWidgets(
      'Selecting a past date updates the calendar',
      (tester) async {
        final date = addDays(today(), -14);

        final monday = addDays(
          date,
          -(date.weekday - 1),
        );

        final target = addDays(monday, 2);

        DateTime? received;

        await pumpCalendar(
          tester,
          initialDate: monday,
          onSelected: (value) => received = value,
        );

        await tester.tap(
          find.text('${target.day}'),
        );

        await tester.pumpAndSettle();

        expect(received, target);
      },
    );

    testWidgets(
      'Logged dates expose an accessibility indicator',
      (tester) async {
        final semantics = tester.ensureSemantics();

        try {
          final date = today();

          await pumpCalendar(
            tester,
            initialDate: date,
            loggedDates: {
              WellnessEntry.calendarDateFor(date),
            },
          );

          await tester.pumpAndSettle();

          expect(
            find.bySemanticsLabel(
              RegExp('has wellness entries'),
            ),
            findsOneWidget,
          );
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'Month heading opens the date picker',
      (tester) async {
        final date = today();
        int callbackCount = 0;

        await pumpCalendar(
          tester,
          initialDate: date,
          onSelected: (_) => callbackCount++,
        );

        await tester.tap(
          find.text(DateFormat.yMMMM().format(date)),
        );

        await tester.pumpAndSettle();

        final pickerFinder = find.byType(
          DatePickerDialog,
        );

        expect(pickerFinder, findsOneWidget);

        final picker = tester.widget<DatePickerDialog>(
          pickerFinder,
        );

        expect(picker.lastDate, date);

        final dialogContext = tester.element(
          pickerFinder,
        );

        final cancelLabel = picker.cancelText ??
            MaterialLocalizations.of(
              dialogContext,
            ).cancelButtonLabel;

        final cancelFinder = find.descendant(
          of: pickerFinder,
          matching: find.text(cancelLabel),
        );

        expect(cancelFinder, findsOneWidget);

        await tester.tap(cancelFinder);
        await tester.pumpAndSettle();

        expect(
          find.byType(DatePickerDialog),
          findsNothing,
        );

        expect(callbackCount, 0);
      },
    );
  });
}
