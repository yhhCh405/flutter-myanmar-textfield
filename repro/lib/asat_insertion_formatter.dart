import 'package:flutter/services.dart';

/// Corrects committed insertion and backspace around a consonant + a-thet pair.
class AsatInsertionFormatter extends TextInputFormatter {
  TextEditingValue? _lastAsatCaret;

  void reset() => _lastAsatCaret = null;

  /// Tracks selection changes that Flutter handles without a formatter call.
  void observeEditingValue(TextEditingValue value) {
    if (!value.selection.isCollapsed) {
      return;
    }
    final caret = value.selection.extentOffset;
    _lastAsatCaret =
        value.composing.isCollapsed &&
            caret <= value.text.length &&
            _hasAsatPairBefore(value.text, caret)
        ? value
        : null;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final previousCaret = _lastAsatCaret;
    reset();
    var caret = oldValue.selection.extentOffset;
    final followsUnexpectedSelection =
        previousCaret != null &&
        previousCaret.text == oldValue.text &&
        oldValue.selection.baseOffset ==
            previousCaret.selection.extentOffset - 3 &&
        caret == previousCaret.selection.extentOffset - 2;
    if (followsUnexpectedSelection) {
      caret = previousCaret.selection.extentOffset;
    }
    if ((!oldValue.selection.isCollapsed && !followsUnexpectedSelection) ||
        !newValue.selection.isCollapsed ||
        !oldValue.composing.isCollapsed ||
        !newValue.composing.isCollapsed ||
        caret < 2 ||
        caret > oldValue.text.length) {
      return newValue;
    }

    // The keyboard can insert a-thet at the right offset but report
    // the caret before the consonant it attaches to.
    if (!followsUnexpectedSelection &&
        _isBurmeseConsonant(oldValue.text.codeUnitAt(caret - 1)) &&
        newValue.selection.extentOffset == caret - 1 &&
        newValue.text == oldValue.text.replaceRange(caret, caret, '\u103A')) {
      return newValue.copyWith(
        selection: newValue.selection.copyWith(
          baseOffset: caret + 1,
          extentOffset: caret + 1,
        ),
      );
    }

    final afterDeletion = caret - 1;
    if (_hasAsatPairBefore(oldValue.text, afterDeletion) &&
        (_isBurmeseConsonant(oldValue.text.codeUnitAt(afterDeletion)) ||
            oldValue.text.codeUnitAt(afterDeletion) == 0x1038) &&
        newValue.selection.extentOffset == afterDeletion - 2 &&
        oldValue.text.replaceRange(afterDeletion, caret, '') == newValue.text) {
      final result = newValue.copyWith(
        selection: newValue.selection.copyWith(
          baseOffset: afterDeletion,
          extentOffset: afterDeletion,
        ),
      );
      _lastAsatCaret = result;
      return result;
    }

    // iOS can place an upstream caret between the consonant and U+103A.
    // Use the cluster's end only for the matching misplaced edit.
    final insideAsatPair =
        !followsUnexpectedSelection &&
        oldValue.selection.affinity == TextAffinity.upstream &&
        caret < oldValue.text.length &&
        _hasAsatPairBefore(oldValue.text, caret + 1);
    if (insideAsatPair) {
      caret++;
    }
    if (!_hasAsatPairBefore(oldValue.text, caret)) {
      return newValue;
    }
    final beforePair = caret - 2;
    // The reported backspace deletes the unit before the entire pair.
    final beforeDeletedUnit = beforePair - 1;
    final deletionCaret = newValue.selection.extentOffset;
    final atPrecedingPairStart =
        _hasAsatPairBefore(oldValue.text, beforeDeletedUnit) &&
        deletionCaret == beforeDeletedUnit - 2;
    // U+102D U+102F is the vowel sequence in ပို. The misplaced
    // backspace can remove U+102F from it instead of the following a-thet.
    final deletesTrailingVowelOfO =
        beforeDeletedUnit > 0 &&
        oldValue.text.codeUnitAt(beforeDeletedUnit - 1) == 0x102D &&
        oldValue.text.codeUnitAt(beforeDeletedUnit) == 0x102F;
    if (beforeDeletedUnit >= 0 &&
        (_isBurmeseConsonant(oldValue.text.codeUnitAt(beforeDeletedUnit)) ||
            oldValue.text.codeUnitAt(beforeDeletedUnit) == 0x102C ||
            deletesTrailingVowelOfO) &&
        (deletionCaret == beforeDeletedUnit || atPrecedingPairStart) &&
        oldValue.text.replaceRange(beforeDeletedUnit, beforePair, '') ==
            newValue.text) {
      return newValue.copyWith(
        text: oldValue.text.replaceRange(caret - 1, caret, ''),
        selection: newValue.selection.copyWith(
          baseOffset: caret - 1,
          extentOffset: caret - 1,
        ),
        composing: TextRange.empty,
      );
    }

    if (followsUnexpectedSelection) {
      return newValue;
    }
    final insertionEnd = newValue.selection.extentOffset;
    if (insertionEnd != beforePair + 1 ||
        newValue.text.length != oldValue.text.length + 1 ||
        !_isSupportedInsertion(newValue.text.codeUnitAt(beforePair)) ||
        newValue.text.replaceRange(beforePair, insertionEnd, '') !=
            oldValue.text) {
      return newValue;
    }

    final insertedText = newValue.text.substring(beforePair, insertionEnd);
    return newValue.copyWith(
      text: oldValue.text.replaceRange(caret, caret, insertedText),
      selection: newValue.selection.copyWith(
        baseOffset: caret + 1,
        extentOffset: caret + 1,
      ),
      composing: TextRange.empty,
    );
  }

  static bool _hasAsatPairBefore(String text, int offset) =>
      offset >= 2 &&
      text.codeUnitAt(offset - 1) == 0x103A &&
      _isBurmeseConsonant(text.codeUnitAt(offset - 2));

  static bool _isSupportedInsertion(int unit) =>
      _isBurmeseConsonant(unit) || unit == 0x1038 || unit == 0x0020;

  static bool _isBurmeseConsonant(int unit) => unit >= 0x1000 && unit <= 0x1021;
}
