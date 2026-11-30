import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osmo_remote/features/remote/remote_contract.dart';
import 'package:osmo_remote/features/remote/view/widgets/alert_sheet.dart';

void main() {
  testWidgets('disconnect sheet offers Reconnect and calls it', (tester) async {
    var reconnects = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showAlertSheet(
              context,
              const CameraAlert(AlertKind.disconnected, 'Camera disconnected', 'Tap Reconnect'),
              onReconnect: () => reconnects++,
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Camera disconnected'), findsOneWidget);
    expect(find.text('Not now'), findsOneWidget);
    await tester.tap(find.text('Reconnect'));
    await tester.pumpAndSettle();
    expect(reconnects, 1);
    expect(find.text('Camera disconnected'), findsNothing);
  });
}
