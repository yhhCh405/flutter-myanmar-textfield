import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_editing_repro/main.dart';

void main() {
  testWidgets('probe starts with the a-thet workaround disabled', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EditingProbe()));

    expect(find.byType(TextField), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      false,
    );
  });
}
