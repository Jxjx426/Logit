@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logit/main.dart';

void main() {
  testWidgets('iPhone-width PWA exposes both tabs and the import action', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const LogitApp());
    expect(find.text('Finance'), findsOneWidget);
    expect(find.text('Calories'), findsOneWidget);
    expect(find.text('Running'), findsNothing);
    expect(find.byTooltip('Import JSON'), findsOneWidget);
    await tester.tap(find.text('Calories'));
    await tester.pump();
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      1,
    );
    expect(find.byTooltip('Import JSON'), findsOneWidget);
  });
}
