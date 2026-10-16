import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacy_vault/ui/widgets.dart';

void main() {
  testWidgets('toasts with an action auto-dismiss after 10 s', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => toast(context, 'Moved 1 item(s) to Trash',
                action: SnackBarAction(label: 'Undo', onPressed: () {})),
            child: const Text('go'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Moved 1 item(s) to Trash'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Moved 1 item(s) to Trash'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Moved 1 item(s) to Trash'), findsNothing);
  });
}
