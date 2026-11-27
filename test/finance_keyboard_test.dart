@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logit/screens/finance_screen.dart';

void main() {
  testWidgets(
    'Finance editor keeps its save button above the iPhone keyboard',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const MaterialApp(home: FinanceScreen()));

      // IndexedDB completes on the browser's event loop.
      final day = find.text('10');
      for (var i = 0; i < 100 && day.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await tester.tap(day);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add transaction'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextField).first,
        'Synthetic keyboard check',
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();

      final save = find.widgetWithText(ElevatedButton, '✨  保存');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(tester.getRect(save).bottom, lessThanOrEqualTo(844 - 320));
      expect(tester.takeException(), isNull);
    },
  );
}
