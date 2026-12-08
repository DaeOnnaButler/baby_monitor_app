import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/models/wellness_category.dart';
import 'package:fetal_monitoring_app_new/widgets/wellness/wellness_category_card.dart';

Future<void> pumpCategory(
  WidgetTester tester, {
  required WellnessCategory category,
  VoidCallback? onTap,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            child: WellnessCategoryCard(
              category: category,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('WellnessCategoryCard', () {
    testWidgets('Displays information for all seven categories',
        (tester) async {
      expect(WellnessCategory.values.length, 7);

      for (final category in WellnessCategory.values) {
        await pumpCategory(
          tester,
          category: category,
        );

        expect(
          find.text(category.title),
          findsOneWidget,
        );

        expect(
          find.text(category.description),
          findsOneWidget,
        );

        expect(
          find.text(category.emoji),
          findsOneWidget,
        );

        expect(
          find.text('Add entry'),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('Tapping a category triggers its callback', (tester) async {
      int tapCount = 0;

      await pumpCategory(
        tester,
        category: WellnessCategory.emotional,
        onTap: () => tapCount++,
      );

      await tester.tap(
        find.text('Emotional wellness'),
      );

      await tester.pumpAndSettle();

      expect(tapCount, 1);
    });

    testWidgets('Add entry triggers the category callback', (tester) async {
      bool opened = false;

      await pumpCategory(
        tester,
        category: WellnessCategory.journal,
        onTap: () => opened = true,
      );

      await tester.tap(find.text('Add entry'));
      await tester.pumpAndSettle();

      expect(opened, isTrue);
    });

    testWidgets('Supports larger accessibility text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(2),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 300,
                      child: WellnessCategoryCard(
                        category: WellnessCategory.pregnancy,
                        onTap: () {},
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      expect(
        find.text('Pregnancy observations'),
        findsOneWidget,
      );

      expect(tester.takeException(), isNull);
    });
  });
}
