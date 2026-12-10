import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_editing_repro/fixtures.dart';
import 'package:myanmar_editing_repro/main.dart';

void main() {
  testWidgets('framework Backspace and Delete trace for each fixture', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EditingProbe()));
    await tester.showKeyboard(find.byType(TextField));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;

    for (final sample in samples) {
      for (final key in [
        LogicalKeyboardKey.backspace,
        LogicalKeyboardKey.delete,
      ]) {
        controller.value = TextEditingValue(
          text: sample,
          selection: TextSelection.collapsed(
            offset: key == LogicalKeyboardKey.backspace ? sample.length : 0,
          ),
        );
        await tester.pump();
        await tester.sendKeyEvent(key);
        await tester.pump();
        // The probe records stock behavior without assuming desired deletion units.
        debugPrint('${key.keyLabel} on $sample → ${controller.text}');
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('framework preserves a simulated IME partial-cluster update', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: EditingProbe()));
    await tester.showKeyboard(find.byType(TextField));
    final controller = tester
        .widget<TextField>(find.byType(TextField))
        .controller!;
    const composing = TextEditingValue(
      text: 'နေ',
      selection: TextSelection.collapsed(offset: 2),
      composing: TextRange(start: 0, end: 2),
    );
    const afterDelete = TextEditingValue(
      text: 'န',
      selection: TextSelection.collapsed(offset: 1),
      composing: TextRange(start: 0, end: 1),
    );
    for (final value in [composing, afterDelete]) {
      tester.testTextInput.updateEditingValue(value);
      await tester.pump();
      expect(controller.value, value);
    }
  });
}
