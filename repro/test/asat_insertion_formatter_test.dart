import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_editing_repro/asat_insertion_formatter.dart';

void main() {
  final formatter = AsatInsertionFormatter();
  setUp(formatter.reset);
  const initial = TextEditingValue(
    text: 'အသတ်တွေ',
    selection: TextSelection.collapsed(offset: 4),
  );
  const misplaced = TextEditingValue(
    text: 'အသကတ်တွေ',
    selection: TextSelection.collapsed(offset: 3),
  );
  const expected = TextEditingValue(
    text: 'အသတ်ကတွေ',
    selection: TextSelection.collapsed(offset: 5),
  );

  test('moves the misplaced consonant to the previous caret', () {
    expect(formatter.formatEditUpdate(initial, misplaced), expected);
    const next = TextEditingValue(
      text: 'အသတ်ကိုတွေ',
      selection: TextSelection.collapsed(offset: 7),
    );
    expect(formatter.formatEditUpdate(expected, next), next);
  });

  test('preserves intentional insertion before the pair', () {
    final beforePair = initial.copyWith(
      selection: const TextSelection.collapsed(offset: 2),
    );
    expect(formatter.formatEditUpdate(beforePair, misplaced), misplaced);
  });

  test('preserves an active composing edit', () {
    final composing = misplaced.copyWith(
      composing: const TextRange(start: 2, end: 3),
    );
    expect(formatter.formatEditUpdate(initial, composing), composing);
  });

  test('preserves the caret and deletes a-thet across four backspaces', () {
    const before = TextEditingValue(
      text: 'အသတ်ကိုတွေ',
      selection: TextSelection.collapsed(offset: 7),
    );
    const first = TextEditingValue(
      text: 'အသတ်ကိတွေ',
      selection: TextSelection.collapsed(offset: 6),
    );
    const second = TextEditingValue(
      text: 'အသတ်ကတွေ',
      selection: TextSelection.collapsed(offset: 5),
    );
    const misplacedCaret = TextEditingValue(
      text: 'အသတ်တွေ',
      selection: TextSelection.collapsed(offset: 2),
    );
    var current = formatter.formatEditUpdate(before, first);
    expect(current, first);
    current = formatter.formatEditUpdate(current, second);
    expect(current, second);
    expect(formatter.formatEditUpdate(current, misplacedCaret), initial);
    expect(formatter.formatEditUpdate(current, initial), initial);
    const wrongDeletion = TextEditingValue(
      text: 'အတ်တွေ',
      selection: TextSelection.collapsed(offset: 1),
    );
    const expectedDeletion = TextEditingValue(
      text: 'အသတတွေ',
      selection: TextSelection.collapsed(offset: 3),
    );
    expect(
      formatter.formatEditUpdate(initial, wrongDeletion),
      expectedDeletion,
    );
    expect(
      formatter.formatEditUpdate(initial, expectedDeletion),
      expectedDeletion,
    );
    expect(
      formatter.formatEditUpdate(
        initial.copyWith(selection: const TextSelection.collapsed(offset: 2)),
        wrongDeletion,
      ),
      wrongDeletion,
    );
    expect(formatter.formatEditUpdate(initial, misplacedCaret), misplacedCaret);
  });

  test('handles the selection-only update before the fourth backspace', () {
    const preceding = TextEditingValue(
      text: 'အသတ်ကတွေ',
      selection: TextSelection.collapsed(offset: 5),
    );
    final thirdBackspace = initial.copyWith(
      selection: const TextSelection.collapsed(offset: 2),
    );
    final remoteSelection = initial.copyWith(
      selection: const TextSelection(baseOffset: 1, extentOffset: 2),
    );
    const fourthBackspace = TextEditingValue(
      text: 'အတ်တွေ',
      selection: TextSelection.collapsed(offset: 1),
    );
    const expectedFourth = TextEditingValue(
      text: 'အသတတွေ',
      selection: TextSelection.collapsed(offset: 3),
    );
    expect(formatter.formatEditUpdate(preceding, thirdBackspace), initial);
    expect(
      formatter.formatEditUpdate(remoteSelection, fourthBackspace),
      expectedFourth,
    );
    expect(formatter.formatEditUpdate(preceding, thirdBackspace), initial);
    formatter.reset();
    expect(
      formatter.formatEditUpdate(remoteSelection, fourthBackspace),
      fourthBackspace,
    );
  });

  test('corrects insertion between repeated a-thet syllables', () {
    const before = TextEditingValue(
      text: 'သက်သက်ကြီး',
      selection: TextSelection.collapsed(offset: 3),
    );
    const incoming = TextEditingValue(
      text: 'သမက်သက်ကြီး',
      selection: TextSelection.collapsed(offset: 2),
    );
    const expected = TextEditingValue(
      text: 'သက်မသက်ကြီး',
      selection: TextSelection.collapsed(offset: 4),
    );
    expect(formatter.formatEditUpdate(before, incoming), expected);
  });

  test('corrects insertion after the second a-thet syllable', () {
    const before = TextEditingValue(
      text: 'သက်မသက်ကြီး',
      selection: TextSelection.collapsed(offset: 7),
    );
    const incoming = TextEditingValue(
      text: 'သက်မသမက်ကြီး',
      selection: TextSelection.collapsed(offset: 6),
    );
    const expected = TextEditingValue(
      text: 'သက်မသက်မကြီး',
      selection: TextSelection.collapsed(offset: 8),
    );
    expect(formatter.formatEditUpdate(before, incoming), expected);
    final beforePair = before.copyWith(
      selection: const TextSelection.collapsed(offset: 5),
    );
    expect(formatter.formatEditUpdate(beforePair, incoming), incoming);
  });

  test('repairs insertion at the logged upstream caret inside the pair', () {
    const before = TextEditingValue(
      text: 'သက်သက်ကြီး',
      selection: TextSelection.collapsed(
        offset: 2,
        affinity: TextAffinity.upstream,
      ),
    );
    const incoming = TextEditingValue(
      text: 'သမက်သက်ကြီး',
      selection: TextSelection.collapsed(offset: 2),
    );
    const expected = TextEditingValue(
      text: 'သက်မသက်ကြီး',
      selection: TextSelection.collapsed(offset: 4),
    );
    expect(formatter.formatEditUpdate(before, incoming), expected);
  });

  test('backspace removes the second a-thet and preserves the suffix', () {
    const incoming = TextEditingValue(
      text: 'သက်က်ကြီး',
      selection: TextSelection.collapsed(offset: 3),
    );
    final loggedIncoming = incoming.copyWith(
      selection: const TextSelection.collapsed(offset: 1),
    );
    const expected = TextEditingValue(
      text: 'သက်သကကြီး',
      selection: TextSelection.collapsed(offset: 5),
    );
    for (final selection in [
      const TextSelection.collapsed(offset: 6),
      const TextSelection.collapsed(offset: 5, affinity: TextAffinity.upstream),
    ]) {
      final before = TextEditingValue(text: 'သက်သက်ကြီး', selection: selection);
      expect(formatter.formatEditUpdate(before, incoming), expected);
      expect(formatter.formatEditUpdate(before, loggedIncoming), expected);
    }
  });

  test('backspaces visarga then a-thet in နေကောင်းလား', () {
    const before = TextEditingValue(
      text: 'နေကောင်းလား',
      selection: TextSelection.collapsed(offset: 8),
    );
    const firstIncoming = TextEditingValue(
      text: 'နေကောင်လား',
      selection: TextSelection.collapsed(offset: 5),
    );
    const firstExpected = TextEditingValue(
      text: 'နေကောင်လား',
      selection: TextSelection.collapsed(offset: 7),
    );
    const secondIncoming = TextEditingValue(
      text: 'နေကေင်လား',
      selection: TextSelection.collapsed(offset: 4),
    );
    const secondExpected = TextEditingValue(
      text: 'နေကောငလား',
      selection: TextSelection.collapsed(offset: 6),
    );
    final first = formatter.formatEditUpdate(before, firstIncoming);
    expect(first, firstExpected);
    expect(formatter.formatEditUpdate(first, secondIncoming), secondExpected);
  });

  test('repairs the unexpected selection after manually placing the caret', () {
    const placed = TextEditingValue(
      text: 'ကယ်လိုရီ',
      selection: TextSelection.collapsed(offset: 3),
    );
    final selected = placed.copyWith(
      selection: const TextSelection(baseOffset: 0, extentOffset: 1),
    );
    const incoming = TextEditingValue(
      text: 'ယ်လိုရီ',
      selection: TextSelection.collapsed(offset: 0),
    );
    const expected = TextEditingValue(
      text: 'ကယလိုရီ',
      selection: TextSelection.collapsed(offset: 2),
    );

    formatter.observeEditingValue(placed);
    formatter.observeEditingValue(selected);
    expect(formatter.formatEditUpdate(selected, incoming), expected);

    formatter.observeEditingValue(placed);
    formatter.reset(); // A new pointer gesture starts an intentional selection.
    formatter.observeEditingValue(selected);
    expect(formatter.formatEditUpdate(selected, incoming), incoming);
  });

  test('preserves the vowel sequence across two backspaces in အပိုင်းက', () {
    const before = TextEditingValue(
      text: 'အပိုင်းက',
      selection: TextSelection.collapsed(offset: 7),
    );
    const firstIncoming = TextEditingValue(
      text: 'အပိုင်က',
      selection: TextSelection.collapsed(offset: 4),
    );
    const firstExpected = TextEditingValue(
      text: 'အပိုင်က',
      selection: TextSelection.collapsed(offset: 6),
    );
    const secondIncoming = TextEditingValue(
      text: 'အပိင်က',
      selection: TextSelection.collapsed(offset: 3),
    );
    const secondExpected = TextEditingValue(
      text: 'အပိုငက',
      selection: TextSelection.collapsed(offset: 5),
    );
    final first = formatter.formatEditUpdate(before, firstIncoming);
    expect(first, firstExpected);
    expect(formatter.formatEditUpdate(first, secondIncoming), secondExpected);
  });

  test('repairs a misplaced tone mark or space after a-thet', () {
    for (final (before, incoming, expected) in [
      ('အပိုင်က', 'အပိုးင်က', 'အပိုင်းက'),
      ('အပိုင်းကနေ', 'အပို င်းကနေ', 'အပိုင် းကနေ'),
    ]) {
      const intendedCaret = TextSelection.collapsed(offset: 6);
      const reportedCaret = TextSelection.collapsed(offset: 5);
      final update = TextEditingValue(text: incoming, selection: reportedCaret);
      expect(
        formatter.formatEditUpdate(
          TextEditingValue(text: before, selection: intendedCaret),
          update,
        ),
        TextEditingValue(
          text: expected,
          selection: const TextSelection.collapsed(offset: 7),
        ),
      );
      expect(
        formatter.formatEditUpdate(
          TextEditingValue(
            text: before,
            selection: const TextSelection.collapsed(offset: 4),
          ),
          update,
        ),
        update,
      );
    }
  });

  test('keeps the caret after a newly inserted a-thet and restores tone', () {
    const before = TextEditingValue(
      text: 'နေကောငလား',
      selection: TextSelection.collapsed(offset: 6),
    );
    const keyboardAsat = TextEditingValue(
      text: 'နေကောင်လား',
      selection: TextSelection.collapsed(offset: 5),
    );
    const expectedAsat = TextEditingValue(
      text: 'နေကောင်လား',
      selection: TextSelection.collapsed(offset: 7),
    );
    final afterAsat = formatter.formatEditUpdate(before, keyboardAsat);
    expect(afterAsat, expectedAsat);
    expect(
      formatter.formatEditUpdate(
        afterAsat,
        const TextEditingValue(
          text: 'နေကေားင်လား',
          selection: TextSelection.collapsed(offset: 6),
        ),
      ),
      const TextEditingValue(
        text: 'နေကောင်းလား',
        selection: TextSelection.collapsed(offset: 8),
      ),
    );
  });
}
