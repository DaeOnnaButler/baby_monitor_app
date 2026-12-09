import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fetal_monitoring_app_new/main.dart';
import 'package:fetal_monitoring_app_new/pages/shared/welcome_page.dart';

void main() {
  group('SoundScope application smoke tests', () {
    testWidgets(
      'SoundScope launches successfully',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());
        await tester.pump();

        expect(find.byType(MyApp), findsOneWidget);
        expect(find.byType(MaterialApp), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SoundScope uses the correct application title',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        final app = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );

        expect(app.title, 'SoundScope');
      },
    );

    testWidgets(
      'SoundScope launches the welcome page',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());
        await tester.pump();

        expect(
          find.byType(WelcomePage),
          findsOneWidget,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'SoundScope disables the debug banner',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        final app = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );

        expect(app.debugShowCheckedModeBanner, isFalse);
      },
    );

    testWidgets(
      'SoundScope provides an application theme',
      (WidgetTester tester) async {
        await tester.pumpWidget(const MyApp());

        final app = tester.widget<MaterialApp>(
          find.byType(MaterialApp),
        );

        expect(app.theme, isNotNull);
      },
    );
  });
}
