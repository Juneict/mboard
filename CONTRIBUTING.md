# Contributing to MBoard

## Try a change

Build the app using the [README](README.md#build-from-source). The app and extension use UIKit. The Swift package contains the composition, layout and completion logic and can be tested independently from the repository root.

```sh
swift test
```

For the UI tests, use an iPhone simulator running iOS 17 or later. Run the practice app once, enable MBoard in iOS Settings, and select it in the practice field using the globe. Make sure the software keyboard is visible, then choose **Product → Test** in Xcode with the **MBoard** scheme.

For tablet layout changes, also run on the 13-inch iPad simulator. `testTabletTypingSizeSurvivesLayersSearchAndRotation` checks enlarged typing rows in both languages, Number Row, symbol switching, emoji search and rotation. Manually inspect the key labels and Burmese character holds, and try a narrower or shorter keyboard window to check that the layout returns toward phone sizing. The core sizing tests cover these space limits independently of the simulator's window modes.

The UI suite opens a loopback-only test form in simulator Safari to verify both vowel orders, deletion and search submission. For manual Safari checks, test a webpage’s search box and a multiline text field. Type `ေ`, `က`, `ျ`, `ာ`, `့` and check for `ကျော့`. Press Search while the syllable is still active and check that the page receives that exact query once and the keyboard closes. In the multiline field, Return should add a newline and leave the keyboard open. Also try Backspace after `ေ`, `က` and check that a single `က` remains.

For haptic validation, use MBoard in a text field in another app on a physical iPhone with vibration enabled. Start with Full Access off and confirm typing and visual alternates work silently. Enable Full Access for MBoard. In Every Keypress, tap a letter, cancel a tap by dragging off the key, and hold and release a character alternate. Expect one tick per accepted key and none for the cancellation. In Alternates Only, hold Burmese က for ဥ and English e for an accent. Expect one tick when the menu opens and none on sliding or release. Choose Off, then revoke access with Every Keypress selected and verify silent typing in both cases. A simulator can verify the setting and resulting text. Feeling the tick requires hardware.

## Report a typing issue

Include the iOS version, host app, keyboard language, and shortest sequence of taps that reproduces the issue. For editing bugs, mark the caret or selection and include the expected and actual text. A made-up example such as `သူကျော|` is enough. For layout issues, identify the key, layer, and whether you tapped or held it.

## Propose a change

Keep key feedback and text insertion responsive. Preserve surrounding text and Burmese spacing. If a change affects composition, deletion or completion, add a regression case under `Tests/` and try it in the practice field. For new dictionary or emoji data, include its upstream version, provenance and redistribution notices.
