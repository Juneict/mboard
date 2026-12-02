# MBoard

<img src="Shared/Brand.xcassets/MBoardMark.imageset/Light.png" alt="MBoard icon" width="80" height="80">

MBoard is an offline English and Burmese (မြန်မာ) keyboard for iPhone and iPad. You can switch languages without leaving the keyboard, complete a Burmese word in the middle of an unspaced sentence, and search emoji in either language.

**[Download MBoard on the App Store](https://apps.apple.com/app/id6839504034)** · Requires iOS or iPadOS 16 or later.

This source tree builds **0.1.3 (build 16)**. See the [changelog](CHANGELOG.md) for features by version.

<p>
  <a href="docs/images/iphone/01-burmese-light.png"><img src="docs/images/iphone/01-burmese-light.png" width="30%" alt="Burmese keyboard in system light mode"></a>
  <a href="docs/images/iphone/02-burmese-dark.png"><img src="docs/images/iphone/02-burmese-dark.png" width="30%" alt="Burmese keyboard in system dark mode"></a>
  <a href="docs/images/iphone/03-emoji.png"><img src="docs/images/iphone/03-emoji.png" width="30%" alt="MBoard emoji picker"></a>
</p>

<details>
<summary>iPad screenshots</summary>
<p>
  <a href="docs/images/ipad/01-burmese-light.png"><img src="docs/images/ipad/01-burmese-light.png" width="31%" alt="Burmese keyboard in system light mode on iPad"></a>
  <a href="docs/images/ipad/02-burmese-dark.png"><img src="docs/images/ipad/02-burmese-dark.png" width="31%" alt="Burmese keyboard in system dark mode on iPad"></a>
  <a href="docs/images/ipad/03-emoji.png"><img src="docs/images/ipad/03-emoji.png" width="31%" alt="MBoard emoji picker on iPad"></a>
</p>
</details>

## Enable MBoard

1. Once MBoard is installed, open **Settings → General → Keyboard → Keyboards → Add New Keyboard**.
2. Choose **MBoard**.
3. In a text field, touch and hold the globe 🌐 and choose **MBoard**.

The practice app’s **Keyboard ထည့်ရန်** guide shows setup first, optional haptics on supported devices second, and the language-switch tip last. **Settings ဖွင့်ရန်** opens the app’s Settings page. Tap outside the practice field or drag the list to hide the keyboard. The installed version appears below Support.

## Typing with MBoard 0.1.3

- Tap the blue **abc** or **ကခ** key immediately left of Space to switch languages. Hold a Burmese key for an alternate or slide to choose a compound. Hold an English letter for its accents. Enable **Number Row** under **Layout & Display** in the MBoard menu for digits in either language. Holding a Myanmar digit enters its ASCII equivalent.
- Choose **Keyboard Height → ပုံမှန်** (Default) or **ပိုမြင့်** (Taller) under **Layout & Display**. Taller adds up to 20% more vertical tapping room without changing letter sizes. Changing Number Row or Keyboard Height closes MBoard once. Tap the text field to resume. Short windows limit the extra height, and compact landscape keeps the default size. Keyboard settings, tips and privacy text use a centered, readable column on wide iPads.
- With **Number Row** on, Burmese **Shift** shows symbols above the top letters’ hold alternatives. English automatic capitals and Caps Lock keep digits; manual one-shot Shift shows symbols.
- Tap **?123** or **?၁၂၃** for numbers and common symbols, including `= % < > [ ] { } \ |`. **÷×** opens more symbols such as `≤ ≥ ≠ ± … —`. Tap the digit-labeled key to return, or **abc** / **ကခ** for letters.
- Tap a suggestion to complete a word, correct a spelling, or restore a missing apostrophe. The top suggestion appears in the center. The keyboard learns locally. **Word Suggestions** controls suggestions and new learning. Hold a learned suggestion to forget it, or use **Clear Learned Words → Clear for Both Languages** under **Typing**.
- Hold Space and drag to move the caret. Double-tap Space after a word in ordinary text to end the sentence. English adapts punctuation and action keys to the field. Email and URL fields use literal spaces. Numeric fields start on symbols when iOS allows the extension.
- Hold the punctuation key with the smiley and lift to open emoji. Browse or search in either language. Hold an emoji for skin tones. Tap **Done** in search to return to typing.
- In Burmese, hold `။` and release for English period `.`. Slide left for comma `,`, then `? ! : ;`. Tap still enters `။`.
- Tap the gear in the MBoard app’s header to open **Keyboard Preferences**. The checkmarks show the selected settings for **အင်္ဂလိပ်စာများ စာလုံးကြီးနှင့်စခြင်း** (Auto-Capitalization) and **အစားထိုးအက္ခရာ** (Key Alternatives). The keyboard applies changes when it opens. Choose **ပြပါ** under **အစားထိုးအက္ခရာ** for a small hint showing the default hold result, such as `ဥ` on `က` or `é` on `e`. Hints start off and apply to both languages.
- Choose **Long-Press Delay → တို** (Short, the default), **ပုံမှန်** (Normal) or **ရှည်** (Long) under **Touch & Feedback** in the MBoard menu. A brief hold shows the default alternate. Keep holding to open all choices. The same preference adjusts the emoji shortcut, Space cursor dragging, Delete repeat start and emoji variations.
- Tap the MBoard logo for a flat menu with **Typing**, **Layout & Display** and **Touch & Feedback** sections. Open **Typing Tips** below the setup section in the MBoard app for Burmese and English examples. The keyboard follows the system appearance.
- On supported iPhones, tap **MBoard** in the iOS Keyboards list and enable **Allow Full Access** for haptics. **နှိပ်တိုင်း** (Every Keypress) is the default. Choose **အစားထိုးအက္ခရာအတွက်သာ** (Alternates Only) for a tick when the default alternate is ready, or **ပိတ်** (Off) for silence. Typing, suggestions and emoji work with Full Access off. [Full Access and privacy](PRIVACY.md#optional-full-access-for-haptic-feedback)

iOS uses its system keyboard in secure fields and in apps that require it.

Version 0.1.3 also offers complete iOS **Text Replacement** shortcuts as suggestions in either language. Tap the expansion to insert it. Enable the separate **Auto Text Replacement** setting to expand complete, unambiguous shortcuts on Space; it starts off. Immediate Backspace can restore the shortcut, and the next Space keeps that occurrence literal. **Word Suggestions** controls the suggestion bar separately. Both features work without Full Access. Manage shortcuts in iOS Settings; changes are requested when the keyboard reopens, subject to the lexicon iOS supplies. Host fields can truncate expansions to their own length limits.

## Build from source

1. On a Mac with Xcode and an iOS simulator runtime installed, open `MBoard.xcodeproj`.
2. Select the **MBoard** scheme and an iPhone or iPad simulator, then choose **Product → Run**. Xcode installs the practice app and its keyboard extension together.
3. For your own iPhone or iPad, select your development team under **Signing & Capabilities** for both the **MBoard** and **Keyboard** targets. Use a unique app bundle identifier and give the extension the same prefix, for example `org.example.mboard` and `org.example.mboard.keyboard`. Register an App Group for both targets and update the group identifier in `Shared/MBoard.entitlements` and `Core/KeyboardPreferences.swift`. Select your paired device and run the app.

## Project information

- [Release notes](CHANGELOG.md)
- [Contributing, running tests, and reporting typing issues](CONTRIBUTING.md)
- [Privacy and on-device storage](PRIVACY.md)
- [Support and contact](SUPPORT.md)
- [Product specification](PROJECT_SPEC.md)
- [Security reporting](SECURITY.md)
- [MIT license for MBoard’s original code](LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md)
