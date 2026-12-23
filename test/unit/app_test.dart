import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tg/app.dart';
import 'package:tg/data/store.dart';
import 'package:tg/screens/settings/passcode.dart';

void main() {
  testWidgets('a passcode locks the app at launch', (tester) async {
    final store = AppStore(simulate: false)
      ..signedIn = true
      ..toggles['passcode=1234'] = true;
    await tester.pumpWidget(TgApp(store: store));
    await tester.pumpAndSettle();
    expect(find.byType(PasscodeLockScreen), findsOneWidget);
    for (final d in ['1', '2', '3', '4']) {
      await tester.tap(find.widgetWithText(TextButton, d));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byType(PasscodeLockScreen), findsNothing);
  });
}
