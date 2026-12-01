import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/features/remote/remote_contract.dart';
import 'package:osmo_remote/features/remote/view/widgets/alert_sheet.dart';

void main() {
  testWidgets('alert sheet shows title and body, OK closes it', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                showAlertSheet(context, const CameraAlert(AlertKind.heat, 'Camera: warm', 'Give it shade')),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Camera: warm'), findsOneWidget);
    expect(find.text('Give it shade'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Camera: warm'), findsNothing);
  });
}
