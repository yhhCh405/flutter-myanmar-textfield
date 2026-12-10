# Myanmar text editing investigation

The reported defect still needs a device reproduction. The findings below establish which layers to compare and which offsets to capture.

## Findings

- Sagatat's `apps/nara_app/lib/speech_workbench.dart` uses a stock multiline `TextField` with a regular controller. The field has no formatter or change handler, and the controller has no listener rewriting text. Speech synthesis receives the text only on request. Keep speech normalization separate.
- On Flutter 3.41.9, the framework's `EditableText` maps `DeleteCharacterIntent` to an action using `CharacterBoundary` for ordinary text. The boundary implementation uses Dart's `characters` package. This identifies a candidate path for hardware keys, including when an OS delegates shortcuts to Flutter.
- The same SDK's iOS `FlutterTextInputPlugin.mm` has a separate `deleteBackward` path. For a collapsed selection it normally selects the preceding UTF-16 code unit, with composed-character handling for emoji, then calls `replaceRange`. A keyboard may also send replacements or marked-text operations. A framework shortcut trace cannot establish which path a particular iOS keyboard used.
- On Android, `InputConnectionAdaptor.java` delegates both `deleteSurroundingText` and `deleteSurroundingTextInCodePoints` to its base implementation. The IME chooses which calls to make. Record the actual edit before assigning ownership.
- Tap positioning is another path. `RenderEditable.getPositionForPoint` delegates to `TextPainter.getPositionForOffset`. If a tap returns the wrong logical offset before any edit is sent, compare Flutter and native layout using the same font and capture the caret position and glyph ranges.
- The closed [Flutter issue #39169](https://github.com/flutter/flutter/issues/39169) reports skipped characters on iOS backspace. Its visible description does not establish the root cause or whether the current symptom matches it.

## Measured segmentation

Dart 3.11.5 with `characters` 1.4.1 produced these UTF-16 boundaries.

| Text | Code points | Boundaries |
| --- | --- | --- |
| နေ | U+1014 U+1031 | 0, 2 |
| မယ် | U+1019 U+101A U+103A | 0, 1, 3 |
| က္က | U+1000 U+1039 U+1000 | 0, 2, 3 |
| နေ 😊 | U+1014 U+1031 U+0020 U+1F60A | 0, 2, 3, 5 |
| 👩‍💻 | U+1F469 U+200D U+1F4BB | 0, 5 |

[Unicode Standard Annex #29](https://www.unicode.org/reports/tr29/) describes default grapheme boundaries and discusses tailoring for editing. Compare the installed segmentation data with the current standard before interpreting a virama boundary. Grapheme boundaries, shaping clusters, orthographic syllables, and deletion steps describe different behaviors. Native behavior on the same keyboard and text is the first comparison for establishing expected deletion and caret movement.

## Evidence needed to isolate the defect

| First divergence | Compare next |
| --- | --- |
| Same selection before the key, but different edit from native | Platform IME events and Flutter platform text-input adapter |
| Tap or arrow yields an unexpected selection before text changes | Framework movement action or engine hit testing, depending on the gesture |
| Correct logical offsets and text, but wrong painted caret | TextPainter and paragraph shaping with matching fonts |
| Correct platform edit arrives, but controller value differs | EditableText update handling and any application callbacks |

## iPhone baseline, December 3, 2026

The user supplied a VM Service trace for software backspace at the end of `နေ`. The controller changed from U+1014 U+1031 with selection 2 → 2 to U+1014 with selection 1 → 1. Both states had an inactive composing range. This confirms removal of U+1031 alone, consistent with the inspected iOS backspace path. The trace does not identify the native method called or establish a Flutter-versus-UIKit difference. UIKit also reported recovered constraint conflicts in keyboard prediction and keyplane views. The trace shows no evidence that those warnings altered the edit.

The reporter expects one backspace from the end of `နေ` to leave standalone `ေ` (U+1031), removing `န` (U+1014). This is a confirmed mismatch with the reporter's expectation. The next comparison is the same edit in native iOS with the same keyboard, both with pasted Unicode text and with the original keystroke sequence. Capture the exact code points of any standalone mark because a dotted circle can be a rendering aid.

The requested editing sequence is `နေ` (U+1014 U+1031) → Backspace → `ေ` (U+1031) → type `ခ` → `ခေ` (U+1001 U+1031). The expected insertion preserves Unicode logical order by placing the new base before the retained pre-base vowel sign. Regression coverage should include both transitions. The reporter confirmed the full sequence in Apple Notes using Apple's Myanmar keyboard on December 10, 2026. This is a native baseline for the visible behavior. The starting input method (typed or pasted), selection and marked text in Notes were not captured. The Flutter fixture trace establishes only the first transition.


## Isolating the iOS divergence

Capture two runs in the Flutter probe using Apple's Myanmar keyboard: one starting from freshly typed text and one starting from the `နေ` fixture. Keep focus in the field from typing through Backspace and replacement. The probe also has a standalone U+1031 fixture to isolate the replacement step from backspace. Test it separately because resetting the controller can reset the keyboard's context.

In a local Flutter engine debug build, trace `deleteBackward`, `setMarkedText:selectedRange:`, and `replaceRange:withText:` at the iOS boundary. Capture selection, marked range, and replacement code points before any mutation. This distinguishes a keyboard-provided replacement from a deletion chosen by the Flutter input view. Match the runs against a stock `UITextView` before selecting a fix. The plain controller snapshots cannot determine which callback was used.

The reporter also confirmed the same Flutter mismatch from freshly typed input in an empty field. The preloaded fixture is therefore unnecessary to reproduce it. The numeric controller trace remains from the preloaded run. The first candidate to check is whether UIKit calls `FlutterTextInputView.deleteBackward` for the key or sends its own replacement. See [FLUTTER_ISSUE.md](FLUTTER_ISSUE.md) for breakpoint commands.

## A-thet insertion and replacement

The December 10 recording shows an edit in the middle of `အသတ်တွေ`. The caret appears near the right edge of `တ်`. After typing, the inserted character appears before or within the expected `တ်` cluster. The keyboard covers the selection and composing offsets and the visible code-point trace belongs to the start of the paragraph. The recording therefore establishes the visible symptom but cannot distinguish a tap resolving to the wrong offset from a replacement targeting the wrong range.

Use the short `အသတ်တွေ` fixture. For insertion after `တ်`, the expected gap is UTF-16 offset 4, between U+103A and the next U+1010. For replacement of the complete `တ်`, the expected range is [2, 4). Capture the selection before the key and the nearby UTF-16 units after it. If the selection is already wrong, inspect caret hit testing first. If the selection is right, compare the iOS keyboard replacement or composing range with the final Dart editing value. Run the same edit in Apple Notes for comparison.

The reporter clarified the exact sequence. Start with `အသတ်တွေ` and place the caret immediately after `အသတ်`, with the goal of inserting `ကို` to produce `အသတ်ကိုတွေ`. Pressing the first key, `က`, already fails. Expected intermediate text: `အသတ်ကတွေ`. Actual text: `အသကတ်တွေ`. In the reported result, `က` is before the intact `တ်` sequence, consistent with insertion at UTF-16 offset 2 instead of the intended offset 4. The text result alone cannot establish whether the tap resolved to offset 2 or the keyboard edit targeted it.

The device trace in `troubleshoot_burmese-tf.txt` shows that the third Backspace correction restores the caret to offset 4. A subsequent selection-only update changes the selection to [1, 2), selecting U+101E (`သ`) without changing the text or composition. The fourth Backspace then deletes that selection. Flutter's `EditableText.updateEditingValue` handles selection-only updates without calling its input formatters. The probe now remembers the previous corrected Backspace for one text edit and recognizes this exact selection and deletion sequence. Pointer interaction, focus changes and explicit probe resets clear that state. Native verification of the updated workaround remains pending.

The repeated a-thet Backspace trace shows an upstream caret at offset 5 in `သက်သက်ကြီး`. The incoming edit deletes U+101E at offset 3 and reports the resulting caret at offset 1, the start of the preceding consonant–a-thet pair. The workaround's previous rule expected offset 3. It now accepts the offset-1 pattern only when the preceding pair is present and the text matches the exact single-code-unit deletion. The corrected edit removes the second U+103A and returns caret offset 5.

In `နေကောင်း|လား`, the trace shows Backspace correctly deleting U+1038 but reporting caret 5 instead of 7. The next Backspace therefore deletes U+102C at offset 4. The workaround now keeps the caret at 7 for that exact tone-mark deletion and can redirect the observed U+102C deletion to U+103A when the preceding caret is after the a-thet pair. The expected final caret is 6.

The `ကယ်|လိုရီ` trace shows a manually placed caret at offset 3 followed by a selection-only update to [0, 1) just before Backspace. The incoming edit deletes U+1000 and leaves the caret at 0. The prior workaround remembered only a caret restored by a previous Backspace. The probe now also remembers a collapsed caret placed after a consonant–a-thet pair. A fresh pointer gesture clears it, and the correction still requires the exact selection and deletion pattern. Expected result: `ကယ|လိုရီ` at offset 2.

In the `အပိုင်း|က` trace, the first Backspace correction restores the caret from offset 4 to 6. The second Backspace arrives with the caret still at 6 but deletes U+102F at offset 3 from the U+102D U+102F vowel sequence. The correction recognizes this adjacent vowel sequence and exact deletion, preserves both vowel signs, and removes U+103A instead. Expected result: `အပိုင|က` at offset 5.

The insertion trace shows the same two-unit displacement for U+1038 and ASCII space as for consonants. From a correctly recorded caret at offset 6, iOS inserts U+1038 before `င်` in `အပိုင်က` and a space before `င်` in `အပိုင်းကနေ`. The formatter now accepts those two recorded characters under the existing exact insertion check. For the space case, offset 6 is between U+103A and U+1038. Moving the space follows the recorded caret, without assuming the user intended to place it after the tone mark.

The latest trace confirms both Backspaces in `နေကောင်း|လား` applied as expected. Retyping U+103A next produces the correct text `နေကောင်လား`, but iOS reports offset 5, before `င်`, instead of 7. Typing U+1038 with that misplaced caret then produces `နေကေားင်လား`. The formatter now corrects the exact U+103A insertion's caret so that the existing tone-mark rule can handle the following edit.
