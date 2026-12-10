# Progress

| Milestone | Status |
| --- | --- |
| Inspect Sagatat editor and Flutter editing paths | Complete for the installed SDK |
| Prepare minimal Flutter reproduction and shared fixtures | Ready for device capture |
| Measure Dart segmentation | Complete for all 15 fixtures |
| Run widget baseline | Runner blocked before test code by denied localhost socket bind |
| Reproduce on current stable and main | Pending device access and SDK download |
| Confirm root cause and write failing upstream regression | Pending platform evidence |
| Submit upstream issue and PR | Pending confirmed defect and verified patch |
| Implement and publish workaround | Pending confirmed defect and verified workaround |
| Integrate into Sagatat | Pending verified workaround |

## Environment

- macOS 26.7 (25G229), Apple silicon.
- Installed Flutter stable 3.41.9, framework 00b0c91f06209d9e4a41f71b7a512d6eb3b9c694, engine 42d3d75a56efe1a2e9902f52dc8006099c45d937, Dart 3.11.5. Used a temporary copy to run the tools.
- The local shell could not resolve github.com for Git. CoreSimulator and ADB were blocked by sandbox restrictions. Device OS, font and IME settings remain unmeasured.
- `myanmar_text_field` remains provisional. The exact-name pub.dev lookup was unavailable, and public GitHub search did not establish availability in the intended owner namespace.
- [Flutter contributor entry point](https://github.com/flutter/flutter/blob/main/CONTRIBUTING.md) checked. Recheck the linked contribution and presubmit requirements for the component identified by the reproduction.

## Capture the first failing edit

1. From `repro/` in a normal terminal, run `flutter create --platforms=ios,android --project-name myanmar_editing_repro .`, `flutter pub get`, then `flutter run -d DEVICE_ID`. Keep the existing `lib/` and `test/` files. Use separate copies of current stable and main when comparing versions.
2. Load `နေ`, `မယ်`, or `က္က` with a sample button. Focus the field, tap at the failure position, and press backspace once. Repeat by typing the sample with the Myanmar IME, since loading a fixture does not exercise composing input. Capture the first wrong step and its controller trace.
3. Repeat the exact edit in UIKit `UITextView` or Android `EditText` using the same input method. Record the device, OS, keyboard and version, input sequence, font, Flutter revision, expected result, actual result and whether the marked range was active. A short recording should include the tap location and the on-screen keyboard.
4. Run `flutter test` to compare framework shortcut behavior and simulated IME updates, and `dart tool/grapheme_trace.dart` to get the installed Dart boundaries. Use a native/platform trace if a stock Flutter field reproduces the defect and these baselines cannot explain it.

## Device baseline, December 3, 2026

The probe ran on the connected iPhone. End-of-word backspace on `နေ` produced `န` with a collapsed caret at UTF-16 offset 1 and no active composition. The reporter also reproduced the same mismatch when typing into an empty Flutter field with Apple’s Myanmar keyboard. The supplied numeric trace captures the preloaded case.

Expected result confirmed by the reporter: `နေ` → `ေ`. Actual on iPhone: `နေ` → `န`. The reporter confirmed the expected full sequence in Apple Notes with Apple's Myanmar keyboard on December 10. The upstream report draft and LLDB commands are in [FLUTTER_ISSUE.md](FLUTTER_ISSUE.md). Callback-level isolation and a matched stock UITextView trace remain pending.

The a-thet insertion/replacement recording was reviewed. Added the shorter `အသတ်တွေ` fixture and moved selection, composing offsets, and indexed UTF-16 units around the caret to the top of the probe trace. The recording establishes the visual symptom. Exact selection and mutation still need a trace from the shorter fixture.

Added an opt-in a-thet insertion workaround to the probe. It moves one committed Burmese consonant from before the consonant–a-thet pair to the previously recorded caret after it, only when removing the inserted consonant recovers the exact previous text. The probe can explicitly place the caret at offset 4 to distinguish input mutation from tap placement. Device verification is pending. The formatter regression tests cover the reported transition, intentional insertion before the pair, and active composition.
