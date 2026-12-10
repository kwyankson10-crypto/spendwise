import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spendwise/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('money formats thousands', () {
    expect(money(1234567.5, 'GH₵'), 'GH₵ 1,234,567.50');
    expect(money(-12, '\$'), '-\$ 12.00');
  });

  testWidgets('record income and expense, balance updates', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SpendWiseApp(skipSplash: true));
    await tester.pumpAndSettle();
    expect(find.text('No transactions this month'), findsOneWidget);

    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Income').last);
    await tester.pump();
    await tester.enterText(find.byKey(const Key('amountField')), '500');
    await tester.tap(find.text('Add income'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add transaction'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amountField')), '120');
    await tester.enterText(find.byKey(const Key('noteField')), 'Lunch');
    await tester.tap(find.text('Add expense'));
    await tester.pumpAndSettle();

    expect(find.text('GH₵ 380.00'), findsOneWidget);
    expect(find.text('Lunch'), findsOneWidget);

    await tester.tap(find.text('Summary'));
    await tester.pumpAndSettle();
    expect(find.text('Spending by category'), findsOneWidget);
    expect(find.text('76%'), findsOneWidget);

    expect((await Store.load()).length, 2);
  });
}
