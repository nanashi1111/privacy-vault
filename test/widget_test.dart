import 'package:calculator_vault/l10n/app_localizations.dart';
import 'package:calculator_vault/screens/calculator_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  // The previous smoke test pumped the whole app (splash, plugins, storage)
  // and looked for a "Calculator" label that is never rendered; it could not
  // pass in a unit-test environment. This one pumps the calculator itself.
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('Calculator evaluates a normal expression without unlocking',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      localizationsDelegates: [AppLocalizations.delegate],
      home: CalculatorScreen(),
    ));
    await tester.pump();

    for (final key in ['1', '2', '+', '3', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    expect(find.text('15'), findsWidgets);
  });

  testWidgets('Pure-digit input goes through the async PIN check without errors',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      localizationsDelegates: [AppLocalizations.delegate],
      home: CalculatorScreen(),
    ));
    await tester.pump();

    for (final key in ['4', '0', '7', '=']) {
      await tester.tap(find.text(key).last);
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.text('407'), findsWidgets);
  });
}
