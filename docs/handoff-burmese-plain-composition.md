# Handoff: Burmese typing without the composition underline

Implemented on the feature branch. The simulator measurements below guided and validated the plain-edit strategy. The original plan follows for reference.
Delete this note once the work is merged and `PROJECT_SPEC.md` describes the result.

## Simulator measurements

On November 30, 2026, the iPhone 18 Pro Max simulator ran iOS 27.2, the only installed iOS runtime. Each probe used an empty field, an English or Burmese prefix ending in a space, and 312 characters of preceding text. The native and web fixture tests also read the final field value independently of the keyboard proxy. Messages used an unaddressed draft.

| Simulator field | P1 delete | P2 interior insertion | P3 separator replacement | P4 placeholder replacement with separator | P5 long window | P6 repeated syllable | Replacement from the end |
| --- | --- | --- | --- | --- | --- | --- | --- |
| UITextField | One scalar | Pass after settling | Pass after settling | Pass after settling | Final text passes. Window shifts. | Pass | Pass |
| UITextView | One scalar | Pass after settling | Pass after settling | Pass after settling | Final text passes. Window shifts. | Pass | Pass |
| Messages | One scalar | Pass after settling | Pass after settling | Pass after settling with short prefixes | P4 could not verify the expanded window. End edits verified. | Pass | Pass |
| Safari search | One scalar | Fail | Fail | Fail | Same interior-edit failures. End edits pass. | Pass | Pass |
| Safari textarea | One scalar | Fail | Fail | Fail | Same interior-edit failures. End edits pass. | Pass | Pass |
| Embedded WKWebView textarea | One scalar | Fail | Fail | Fail | Same interior-edit failures. End edits pass. | Pass | Pass |
| Notes | Unavailable in this runtime | — | — | — | — | — | — |

The alternative removed the changing suffix from the caret and inserted its replacement. It produced the expected scalar sequences for changing ကို to ကီု, binding the vowel-first placeholder, and completing the pending stack. The web fields could put ိ before the base when moving one position back and could leave a separator after an interior replacement. The native fields also omitted marked text from their proxy context. Omission alone cannot identify WebKit.

The implementation uses the visible boundary and verifies individual edits. Where an interior insertion is directly observable it can avoid deleting anything. Where the host snaps to the beginning of the grapheme, the editor first restores and checks the original caret. A hidden or ambiguous boundary can keep the editable part of a syllable marked. The marked-web unit tests now explicitly model a one-grapheme window. The 458 recorded sequences also exercise a proxy that hides marks and moves by graphemes.

The final interaction checks showed ကျော့ without a composition underline in the practice field, Safari search and a Messages draft. Safari submitted the query once, dismissed the keyboard and preserved both sides of a mid-field edit. The long textarea also exercised vowel replacement and whole-letter conversion.

All 75 Swift tests and all 34 MBoard simulator UI tests passed. A separate simulator fixture checked the final extension key by key in a single-line UITextField and an embedded WKWebView. Both had the expected text and no active marked range or web composition. The Release simulator build also passed.

The measurement keyboard, probe launcher and text logging were removed from the project. The simulator-only native UI assertion reads UIKit’s marked range in the test practice field. Physical-device checks in Safari, Messages and a third-party web view remain pending a maintainer request.

## Goal

While a Burmese syllable is being composed, some apps draw a blue underline under it. Remove that underline wherever possible.

Priorities, in order:

1. Correct, standard Unicode output. No duplicated, lost or misordered characters.
2. Reliable behavior across hosts, such as Safari, Notes, Messages and third-party apps with web views.
3. No underline.

If removing the underline in some host would risk priority 1 or 2, keep the underline there. Keep it only for the affected syllable, and document the limitation.

Read `PROJECT_SPEC.md` (the composition bullet under typing behavior) and `CONTRIBUTING.md` before starting. Follow the repository `AGENTS.md`: validate on a simulator, and use a physical device only when the maintainer asks.

## Background

### Where the underline comes from

The underline is the host's rendering of marked text, the same provisional-text mechanism Chinese and Japanese IMEs use. A keyboard extension can't style it or hide it. `UITextDocumentProxy` only provides `setMarkedText(_:selectedRange:)` and `unmarkText()`. It has no attributed-text variant and no access to the host's `markedTextStyle`. **The only way to avoid the underline is to not leave text marked.**

### Where marked text is used today

All composition logic is in `Core/BurmeseComposition.swift`:

- `BurmeseComposition` is pure. It holds the active syllable, `text`, and applies reordering rules (`append`, `movesBefore`, `replacedMarks`, stacking with ္, and the placeholder `"\u{200C}ေ"` for vowel-first input).
- `BurmeseHostEditor` writes that syllable into the host through the `BurmeseEditHost` protocol: `insert`, `mark`, `unmark`, `deleteBackward`, `moveCaret(byUTF16:)` and `context`.

`Keyboard/KeyboardViewController.swift` implements the protocol in `ProxyEditHost`, which calls `UITextDocumentProxy` methods. It drives the editor through `editor.type`, `editor.backspace`, `editor.finish`, `editor.check` and `editor.contextForSuggestions`. Return/Search has a special case for an active mark around line 1078.

There are two write paths in `BurmeseHostEditor.type`:

- **Plain path (`writePlain`).** Used once a syllable is anchored in plain text. It finds the differing scalars and moves the caret back. When it only inserts, it inserts. When it has to remove scalars, it first inserts a zero-width space (U+200B) as a grapheme separator, verifies that the space appears, inserts the replacement before it, then deletes the replaced scalars and the separator one at a time. It falls back to inserting the key literally if the host rejects the separator. No underline.
- **Marked path (`host.mark`).** Used for the first key of a syllable, for vowel-first syllables and for WebKit-like hosts. After marking, it reads `context` back:
  - `hostOmitsMark = updated.before == markBoundary` detects hosts whose `documentContextBeforeInput` leaves out marked text. Safari does this, and so do some native fields. **Detection is based on behavior, not on which app it is.**
  - If `key == "ေ" || owner != nil`, the mark is kept (persistent underline).
  - Otherwise, if the host exposes the full range unambiguously, or omits the mark, it calls `unmark()` within the same key event. Nothing is drawn, and the syllable continues on the plain path.
  - In hosts that omit the mark, once the base is plain, later marks go into a new marked range after `committedPrefix`. That range stays marked until the next syllable, a space or a caret change. **This is the main source of the underline in Safari.** It was added in commit `07c5eaa` to fix incorrect composition in Safari.
  - Commit `da24ea0` added a special case that commits a repeated syllable when the visible window looks identical before and after the edit.

### Why the marked path exists

- WebKit moves the caret by whole grapheme clusters, so `moveCaret` can't land between a base and its marks. Inserting ိ before ု in place is unreliable.
- WebKit's surrounding text is bounded and leaves out marked text. Delete-then-repair could not prove what had been deleted, and that caused duplicated syllables.
- A vowel-first syllable rewrites its leading scalars (the placeholder `ZWNJ + ေ` becomes `base + ေ`). The original reason for marking it was web fields, not native ones.

### Current underline behavior

| Host behavior | Underline today |
| --- | --- |
| Native field, standard order (base, medials, vowels) | None (unmarked within the same key event) |
| Any host, syllable starting with ေ | Until the base and marks are done |
| Native field with too small a window to verify the mark | Until the syllable ends |
| Host that omits marked text (Safari and some native fields), marks after the base | Until the syllable ends |

The maintainer confirmed that the underline appears in native fields as well as Safari.

## Plan

Use three phases. Don't start phase 2 before phase 1 has produced data.

### Phase 1: Measure host behavior (no behavior change)

Goal: learn, for each host, whether plain editing can be done and verified safely.

1. Add temporary diagnostic logging, using `os.Logger` with subsystem `com.eimg.mboard.keyboard` and category `composition`. A thin wrapper in `ProxyEditHost` works well. For every `insert`, `mark`, `unmark`, `deleteBackward` and `moveCaret`, log:
   - the call and its argument as scalar code points (for example `U+1000 U+102D`), because Myanmar text is unreadable in logs;
   - `documentContextBeforeInput` and `documentContextAfterInput` as code points (for example the last 12), both immediately after the call and on the next `textDidChange`;
   - `documentIdentifier` and `selectedText`.

   Keep the logging behind a compile-time flag (for example `#if COMPOSITION_DIAGNOSTICS`) or remove it before merging. **Never log text in release builds.** This is a privacy requirement (see `PRIVACY.md`).
2. Add a temporary measurement mode (debug-only) that performs scripted probes instead of normal composition. It can be triggered by a hidden long-press or a debug flag. Probes to run in each host, starting from an empty field and from a field ending in `abc ` or `က `:
   - **P1, scalar delete:** insert `ကို` (`U+1000 U+102D U+102F`), call `deleteBackward` once, then read the context. Did one scalar disappear or the whole cluster? Is the result readable immediately, or only after the next run loop?
   - **P2, caret inside a cluster:** insert `ကု`, `moveCaret(-1)`, insert `ိ`, `moveCaret(+1)`. Is the result `ကို` in standard order, and is the caret back at the end?
   - **P3, separator strategy:** run `writePlain`'s exact sequence for replacing ိ with ီ in `ကို`. Is the final text correct, and are no extra ZWSP characters left?
   - **P4, vowel-first placeholder:** insert `U+200C U+1031` as plain text, then replace it with `U+1000 U+1031` using the plain path. Check the final text, with no leftover ZWNJ.
   - **P5, bounded window:** repeat P1 to P4 after about 300 characters of existing text. Does the window still verify each edit? Does `documentContextBeforeInput` shift?
   - **P6, repeated syllable:** type `ကို` twice in a row. The visible window can look the same, which is the `da24ea0` case.
3. Hosts to measure on the simulator (iPhone, iOS 17 or later; also the latest iOS if available):
   - the practice app field (`UITextField` and `UITextView`);
   - Notes;
   - Messages;
   - Safari: a page search box and a `<textarea>`. The UI suite's loopback form in `UITests/TypingTests.swift` (`testBurmeseEditingInSafari`) is a ready-made page;
   - a `WKWebView` host if one is available. The App Store isn't available on the simulator, so note this host for later device checks.

   Read logs with:

   ```sh
   xcrun simctl spawn booted log stream --level debug \
     --predicate 'subsystem == "com.eimg.mboard.keyboard" AND category == "composition"'
   ```
4. Record results as a table: host by probe, with pass, fail or "needs next run loop". Add the table to this note or the PR description. Developer judgment decides how far phase 2 can go.

Decision rules for phase 2:

- If P1 to P4 pass and verify immediately or on the next key event in a host class, use plain editing there.
- If P2 fails but P1 and P3 pass, reorder by deleting the tail one scalar at a time and inserting it again. Only do this where the delete can be verified from the context.
- If deletion can't be verified (P1 or P5 fails), keep marked text in that host class. Shorten it as described in phase 2, step 4.

### Phase 2: Use plain editing where it's safe

Use the smallest change to `BurmeseHostEditor` that the data supports. Preserve every existing test.

1. **Vowel-first syllables in hosts that verify plain edits.** Insert the placeholder `"\u{200C}ေ"` as plain text instead of marking it. When the base arrives, let `writePlain` turn it into `base + ေ`. `BurmeseComposition.append` already produces the text. Only the host write changes. Remove the `key == "ေ"` exception to the immediate unmark, at least for hosts that verify. Check the stacking cases that rewrite earlier scalars: `pendingStackBase`, `င်္ေ`, and ္ after `base + ေ`. Also check multi-scalar compound keys after ေ.
2. **Marks after the base in hosts that omit marked text.** If phase 1 shows these hosts verify plain edits, stop opening a marked range after `committedPrefix`. Use `writePlain`, or the verified delete-and-reinsert variant. If they don't verify, keep the current behavior.
3. **Mark only as a fallback, per syllable.** After every plain edit, compare the host context with the expected text (`boundary + pending.text`, accounting for window shifts with `sameLeftBoundary`). If it doesn't match, **don't guess**. Undo only what can be proven, or leave the text as it is. Then either:
   - (preferred) continue the rest of this syllable on the marked path, which is reliable but shows the underline; or
   - end ownership with `self = BurmeseHostEditor()` and insert later keys literally. Use this only when even marking is unsafe.

   Never insert the key literally if that would produce non-standard order, unless every other option has failed.
4. **Shorten any remaining marks.** Where marks remain, commit as soon as no future key can change the marked tail. Use `BurmeseComposition`'s rules (`movesBefore`, `replacedMarks`, the `closed` and `endsSpelling` states, and stack state) to compute that. Add a pure helper such as `BurmeseComposition.canStillChangeTail` with its own unit tests.
5. Keep these working:
   - suggestions: `contextForSuggestions` must still return `before + active syllable` in every mode;
   - Return/Search with an active syllable (around `KeyboardViewController.swift:1078`): the page must receive the exact query once, and the keyboard must close for Search;
   - Backspace partway through a syllable (`backspace(in:)`), including the web marked-backspace branch;
   - ownership invalidation on caret, selection and document changes (`check`, `owns`);
   - mixed-script automatic spacing, which inserts a space between English and Burmese, including Burmese input starting with ေ.

### Phase 3: Tests, docs and cleanup

1. Extend the fake host in `Tests/HostEditingTests.swift` (`EditingHost`). It already models `limit`, `deletesScalar`, `hidesLeft`, `excludesMark`, `rejectedInput` and `hidesLeftAfterDeletion`. Add flags that match phase 1's findings, for example:
   - `movesByGrapheme`: `moveCaret` snaps to grapheme boundaries, like WebKit;
   - `delayedContext`: context updates only after a simulated run loop.

   Add one test per phase 1 probe and per host class. Each test asserts the final text, the absence of marked text (`host.marked == nil`) where plain editing is expected, and the fallback to marking where it isn't.
2. Regression cases that must keep passing: everything in `HostEditingTests` (especially `testVowelFirstSyllableUpdatesMarkedRangeWithoutMovingTheWebCaret`, `testBackspaceAndRetypeInWebMarkedSyllable`, `testFinishingAlreadyCommittedMarkIsIdempotent` and `testFinishingRepeatedSyllableWithOneVisibleGrapheme`), plus the 458-sequence Gboard fixture (`testRecordedGboardTapsThroughHostEditor`). Update tests that assert marking only when the new behavior is meant to replace it. Say so in the PR.
3. Run `swift test` from the repository root. Then run the UI suite on an iPhone simulator, following `CONTRIBUTING.md` (the **MBoard** scheme, with MBoard enabled and selected first). At minimum, `testBurmeseEditingInSafari`, `testBackspaceWhileVowelFirstSyllableIsActive`, `testBurmeseKyawWithDotBelow`, `testBurmeseAndEnglishInTextView` and `testMixedScriptSpacingInThePracticeField` must pass.
4. Manual simulator checks (from `CONTRIBUTING.md`), now also looking for **no underline**:
   - In Safari's search box and a multiline field: `ေ က ျ ာ ့` gives `ကျော့`. Search sends the exact query once and closes the keyboard. Return in multiline adds a newline. Backspace after `ေ`, `က` leaves a single `က`.
   - In Notes and Messages: the same sequence, plus `က ု ိ` and `က ိ ု` (both give `ကို`), and a repeated syllable.
5. Remove the phase 1 diagnostic code and measurement mode, or keep them compiled out by default.
6. Update docs:
   - `PROJECT_SPEC.md`: replace "For syllables starting with ေ, update the host's marked text … In Safari, keep reorderable vowel marks in the active marked range" with the new rule. Plain composition is the default, marked text is a verified fallback, and the remaining limitation names the host classes that still show an underline.
   - `CHANGELOG.md`: add a user-facing line under the in-development version.
7. Physical-device checks (Safari, Messages and a `WKWebView` app) only when the maintainer asks. List them in the PR as pending until then.

## Risks

- **Duplicated syllables (regression of `07c5eaa` and `da24ea0`).** This happens if a plain delete can't be verified. Mitigation: verify every step, and fall back to a mark.
- **Context lag.** `documentContextBeforeInput` can describe a state before the latest edit until the next run loop. `writePlain` already predicts `owner` instead of reading it back immediately. Keep that pattern.
- **Hosts that filter characters.** Some fields strip ZWSP or ZWNJ. Existing handling: `testReplacementInAFieldThatFiltersZeroWidthSpace`. The placeholder ZWNJ needs the same treatment.
- **Web pages with autocomplete or controlled inputs** may react to every intermediate plain edit (for example, flickering search suggestions). This is acceptable if the final text is correct. Note it if it's observed.

## Definition of done

- In native fields, no underline appears in normal typing, including vowel-first syllables.
- In Safari, no underline appears if phase 1 shows plain editing is verifiable. Otherwise the underline is shorter, and the limitation is documented.
- Output is identical to today for all fixture sequences. No new duplicate or loss cases appear.
- `swift test` and the UI suite pass. The spec and changelog are updated. Diagnostic code is gone or compiled out.
