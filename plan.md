# Flutter Myanmar Unicode Text Editing — Upstream Fix and Open-Source Workaround

## Objective

Investigate and permanently fix Myanmar Unicode text editing defects in Flutter.

Deliver two independent solutions:

1. A production-quality upstream pull request to flutter/flutter.
2. A reusable workaround package published to pub.dev, provisionally named `myanmar_text_field`.

The issue was discovered while developing Sagatat, a Flutter application for offline Burmese and English TTS and STT.

Flutter TextField exhibits incorrect editing behavior around Myanmar combining characters, especially:

- U+103A — အသတ်
- U+1031 — သဝေထိုး
- U+1039 — Virama
- Myanmar medial consonants
- Myanmar vowel signs
- Stacked consonants

Do not assume that all these characters share the same root cause.

## Phase 1 — Investigation

- Inspect the original Sagatat text field implementation.
- Eliminate application-level controller mutations, input formatters and normalization issues.
- Create a minimal reproducible Flutter application.
- Test the latest Flutter stable and main branches.
- Record exact Flutter versions, engine revisions, OS versions, fonts and keyboard configurations.
- Compare Flutter editing behavior with native UITextView and EditText.
- Investigate historical Flutter issues, including https://github.com/flutter/flutter/issues/39169.
- Search for existing issues, fixes and relevant Unicode editing changes.
- Inspect Unicode grapheme segmentation and Myanmar orthographic conventions.

Investigate relevant components:

- EditableText
- RenderEditable
- TextPainter
- TextEditingController
- TextEditingValue
- CharacterBoundary
- TextEditingDelta
- Flutter platform text input integration
- iOS FlutterTextInputPlugin
- Android InputConnection implementation
- Flutter engine text layout
- SkParagraph
- ICU and HarfBuzz where relevant

Capture:

- Unicode code points.
- UTF-16 offsets.
- Grapheme boundaries.
- Glyph positions.
- Caret positions.
- Selection ranges.
- Composing ranges.
- Input method editing events.
- Backspace and forward-delete behavior.

Determine the exact responsible component through evidence, not speculation.

Do not modify Flutter's Unicode segmentation behavior globally without establishing that such a change is correct.

## Phase 2 — Upstream Flutter fix

Read the current Flutter contributor guidelines.

Create or use a fork of flutter/flutter without modifying the user's existing Flutter SDK installation.

Create a dedicated feature branch.

Before implementing the fix:

- Write a minimal failing regression test.
- Establish expected behavior using Unicode specifications, platform conventions and actual Myanmar editing requirements.
- Identify whether the problem belongs to the Flutter framework, engine or an upstream dependency.

Implement the smallest robust fix at the correct architectural layer.

Requirements:

- Preserve correct behavior for other languages.
- Preserve emoji sequences and supplementary Unicode characters.
- Preserve IME composition.
- Preserve accessibility.
- Avoid hardcoded Myanmar-specific exceptions unless justified by established editing conventions.
- Do not confuse UTF-16 code units, Unicode code points, grapheme clusters and orthographic syllables.
- Do not assume every backspace operation should delete an entire grapheme cluster.
- Do not introduce unnecessary public APIs or dependencies.

Run relevant framework and engine tests.

Run formatting, static analysis and applicable presubmit checks.

Prepare a GitHub issue containing:

- Clear title.
- Minimal reproducible code.
- Exact reproduction steps.
- Expected behavior.
- Actual behavior.
- Environment details.
- Screen recording where available.
- Confirmed root cause.
- References to historical issues.

Prepare the upstream pull request containing:

- Problem description.
- Root cause analysis.
- Implementation explanation.
- Regression tests.
- Before-and-after evidence.
- Compatibility considerations.
- Related issue reference.

Submit the issue and PR when the necessary repository access, author authorization and contribution requirements are satisfied.

Do not claim that the PR has been merged unless it actually has.

## Phase 3 — Workaround package

Create a standalone Flutter package outside the Sagatat workspace.

Proposed package name: `myanmar_text_field`.

Check pub.dev and GitHub name availability before finalizing.

Choose the workaround architecture based on the confirmed root cause.

Preference order:

1. Pure Dart solution using existing public Flutter APIs.
2. Minimal custom editing widget or editing behavior.
3. Native-backed text editor using platform views, if necessary.

Avoid copying large portions of Flutter source unless absolutely necessary.

The package must not require a custom Flutter SDK fork.

Provide a familiar public API with documented compatibility differences:

```dart
MyanmarTextField(
  controller: controller,
  focusNode: focusNode,
  maxLines: 5,
  decoration: const InputDecoration(
    hintText: 'စာရိုက်ရန်',
  ),
)
```

Support:

- Burmese text.
- English text.
- Mixed-language text.
- Unicode combining characters.
- Supplementary Unicode characters.
- Multiline editing.
- Insertion and deletion.
- Cursor positioning.
- Selection.
- Clipboard operations.
- Undo and redo.
- Keyboard composition.
- Programmatic controller updates.
- Focus management.
- Accessibility.
- Proper resource disposal.

If native platform views are required, prevent editing-state synchronization loops, preserve marked text and verify platform view keyboard focus behavior.

Document any differences from Flutter TextField.

## Phase 4 — Regression testing

Use shared test fixtures for upstream and package implementations.

Include:

- နေ
- ရေး
- မယ်
- ကျောင်း
- မြန်မာ
- မင်္ဂလာပါ
- ကောင်းပါတယ်
- က္က
- Hello မြန်မာ
- နေ 😊

Test:

- Backspace.
- Forward delete.
- Insertion within existing words.
- Cursor movement.
- Tap-based cursor positioning.
- Selection of individual combining marks where appropriate.
- Replacement of selected text.
- Copy and paste.
- IME composing ranges.
- Undo and redo.
- Programmatic text changes.
- Long multiline paragraphs.
- Mixed-script editing.

Also test other complex scripts, combining accents, emoji ZWJ sequences and surrogate pairs to prevent regressions.

Provide automated unit tests, widget tests and integration tests as appropriate.

Use real devices to verify behavior that cannot be reliably simulated through Flutter widget tests.

## Phase 5 — Package publication

Prepare the package for pub.dev.

Include:

- README.md
- CHANGELOG.md
- LICENSE
- CONTRIBUTING.md
- API documentation
- Working example application
- Regression tests
- Supported platform documentation
- Known limitations
- CI workflow
- Screenshots or demonstration video
- Upstream Flutter issue and PR links

Use a suitable open-source license while preserving any third-party license obligations.

Run:

```bash
dart format .
flutter analyze
flutter test
dart pub publish --dry-run
```

Use additional package quality and compatibility checks where appropriate.

Publish an initial version, preferably 0.1.0, after verification and necessary publisher authorization.

Do not publish placeholder functionality or unverified platform support.

## Phase 6 — Sagatat integration

Replace the affected editor in Sagatat with the verified workaround package.

Keep TTS normalization separate from text editing.

Verify the original reproduction scenario no longer occurs.

Ensure the workaround does not interfere with speech synthesis, text persistence or application state management.

## Phase 7 — Long-term maintenance

Maintain compatibility with supported Flutter versions.

When the upstream Flutter fix reaches stable:

- Document the minimum Flutter version containing the fix.
- Provide migration instructions.
- Prefer restoring standard Flutter TextField behavior when the workaround is no longer needed.
- Avoid maintaining redundant functionality indefinitely.

## Engineering constraints

- Root cause first; implementation second.
- Do not fabricate test results.
- Do not assume native editors automatically solve the problem.
- Do not introduce broad Unicode behavior changes without regression coverage.
- Preserve existing user changes.
- Use clean, maintainable architecture.
- Document all public APIs.
- Maintain PROGRESS.md and ROOT_CAUSE.md.
- Record architectural decisions and supporting evidence.

Work autonomously through investigation, implementation, testing and preparation for publication.

Ask for input only when required for device testing, authentication, contribution agreements, public publication or consequential unresolved decisions.

Begin by investigating and reproducing the issue.
:::5. Definition of success
Milestone	Status
Confirm root cause	Pending
Reproduce on current Flutter main	Pending
Write failing upstream regression test	Pending
Implement framework or engine fix	Pending
Submit Flutter PR	Pending
Implement workaround package	Pending
Publish to pub.dev	Pending
Integrate into Sagatat	Pending
Upstream PR merged	Pending