# iOS Myanmar keyboard removes the pre-base vowel when backspacing in a Flutter TextField

## Reproduction

1. Run a Flutter iOS app with a standard multiline `TextField` and no input formatters. The reproduction app is in `repro/`.
2. Select Apple's Myanmar keyboard. Start with an empty field and type `နေ`.
3. Keep focus and the caret at the end. Press the software keyboard's Backspace key once.
4. For comparison, do the same in Apple Notes. After Backspace, type `ခ`.

| Step | Reported Apple Notes behavior | Flutter behavior |
| --- | --- | --- |
| Type initial syllable | `နေ` | `နေ` |
| Backspace once | `ေ` | `န` |
| Type `ခ` | `ခေ` | Exact resulting text not captured |

The mismatch also occurs with a preloaded fixture. For that case, the Flutter controller changed from U+1014 U+1031 at UTF-16 caret offset 2 to U+1014 at offset 1. Composition was inactive in both snapshots. The freshly typed reproduction was confirmed by the reporter.

Tested with Flutter 3.41.9 (framework 00b0c91f06, engine 42d3d75a56) on a physical iPhone using Apple's Myanmar keyboard. Record the exact iOS version and verify on current stable and main before filing.

Related historical report: [flutter/flutter#39169](https://github.com/flutter/flutter/issues/39169).

## Local debugger notes

Use a Debug deployment of the repro in Xcode and add these symbolic breakpoints before reproducing. These names match the iOS engine source in the tested SDK.

```lldb
breakpoint set -n '-[FlutterTextInputView deleteBackward]'
breakpoint set -n '-[FlutterTextInputView replaceRange:withText:]'
breakpoint set -n '-[FlutterTextInputView setMarkedText:selectedRange:]'
breakpoint set -n '-[FlutterTextInputView insertText:]'
```

Breakpoints should show resolved locations after the Flutter framework loads. If names cannot be resolved in the shipped binary, use a local symbolized Debug engine build. On the single Backspace keypress, capture the first callback and its backtrace. A `replaceRange:withText:` callback underneath `deleteBackward` is Flutter's own replacement. A direct replacement from UIKit is a different path. Record selection, marked range, and replacement text across this keypress and the following insertion before deciding where to patch.

## Additional iOS reproduction involving a-thet

In a stock Flutter field, load `အသတ်တွေ`. Move the caret immediately after `အသတ်` and press the `က` key as the first step toward inserting `ကို`.

- Expected after the first key: `အသတ်ကတွေ`.
- Reported actual: `အသကတ်တွေ`.
- Intended final text after finishing the insertion: `အသတ်ကိုတွေ`.

Capture the caret offset before the key. The reported insertion is consistent with offset 2, before `တ်`, while the intended offset is 4, after U+103A. Compare with the same tap and insertion in a native editor. The relationship to the vowel backspace defect is unverified.
