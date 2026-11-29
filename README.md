# MBoard

<img src="Shared/Brand.xcassets/MBoardMark.imageset/Light.png" alt="MBoard icon" width="80" height="80">

MBoard is an offline English and Burmese (မြန်မာ) keyboard for iPhone and iPad. You can switch languages without leaving the keyboard, complete a Burmese word in the middle of an unspaced sentence, and search emoji in either language.

**[Download MBoard on the App Store](https://apps.apple.com/app/id6839504034)** · Requires iOS or iPadOS 16 or later.

<p>
  <img src="docs/images/iphone/01-burmese-light.png" alt="Burmese keyboard in light mode on iPhone" width="31%">
  <img src="docs/images/iphone/02-burmese-dark.png" alt="Burmese keyboard in dark mode on iPhone" width="31%">
  <img src="docs/images/iphone/03-emoji.png" alt="MBoard emoji picker on iPhone" width="31%">
</p>

The screenshots show version **0.1** (build 11), now on the App Store. **0.1.1** (build 12) is pending App Store review. Building from source gives you **0.1.2** (build 13), currently in development. See the [release notes](CHANGELOG.md) for changes by version.

## Enable MBoard

1. Once MBoard is installed, open **Settings → General → Keyboard → Keyboards → Add New Keyboard**.
2. Choose **MBoard**.
3. In a text field, touch and hold the globe 🌐 and choose **MBoard**.

Open the MBoard app to practice typing and read the Myanmar setup instructions. Tap outside the practice field or drag the list to hide the keyboard. In 0.1.2, the instructions show the shared path to the Keyboards list once. From that list, choose **Add New Keyboard** to add MBoard or tap **MBoard** to enable optional haptic feedback. Tap **Settings ဖွင့်ရန်** below the instructions to open Settings. From MBoard’s app settings, tap **Keyboards** to reach **Allow Full Access**. The installed version appears below Support.

## Typing with the App Store version (0.1)

Tap **abc** or **ကခ** at the bottom left to switch languages. Hold a Burmese key for alternate characters. Tap a suggestion to finish a Burmese word even in the middle of an unspaced sentence. Double-tap Space after a word for the sentence ending in the active language. Hold the punctuation key marked with a smiley to search emoji in English or Burmese.

Tap the settings gear to change capitalization, suggestions or keyboard appearance. Typing, suggestions and emoji search all work with **Full Access** off.

## Using the 0.1.1 keyboard

- The blue **abc** or **ကခ** key switches languages. Start a word in the other language and MBoard inserts a space. Hold a Burmese key and slide to choose a stacked consonant, such as **က္က** on **က**.
- Tap an English suggestion and keep typing to start the next word. The top suggestion stays in the center. Typing **Im** offers **I'm**. Typing **well** keeps **we'll** available as an alternative. Tap a correction while typing or when editing an existing word, or choose a suggested split such as **thank you** for **thankyou**. English uses Apple’s on-device dictionary. Burmese uses a bundled word list and everyday phrases, including inside text written without spaces.
- Suggestions you pick and English words you repeatedly finish typing move up for future matches. The preceding English word can influence which suggestion appears first. Long-press a learned suggestion and choose **Forget This Suggestion** to reset its ranking. To reset both languages, tap the MBoard logo and choose **Clear Learned Words → Clear for Both Languages**.
- Hold the punctuation key marked with a smiley for one full emoji list, with your saved recents and common emoji first. Search in English or Burmese, including everyday queries such as “happy”, “thanks” and “love”, or touch and hold an emoji for skin tones. Tap the left arrow to go back one step from skin tones, search results or the emoji list. To resume typing directly from search, tap **Done** or the app’s text field.
- The keyboard follows the system appearance. Tap the MBoard logo for **Auto-Capitalization** and **Word Suggestions**. The Auto-Capitalization panel shows an example for each choice. Tap a choice to save it, then tap Back to return to typing. Word Suggestions starts on. By default, Auto-Capitalization capitalizes sentence starts and every English word in mixed text, as in **ဒီမှာ App Store ကိုဖွင့်ပါ**. You can also choose sentence starts only, capitalize sentence starts and the first English word after Burmese, or turn it off.
- Choose **Burmese Typing** or **English Typing** under **Typing Tips** at the bottom of the logo menu for help with the active language. Burmese explains holding and releasing a key in place and building stacked consonants with **္**. English explains cursor dragging and double-Space punctuation. Tap **Back** to resume typing, or the keyboard/down-arrow button at the top right to hide the keyboard.
- Double-tap Space after a word to insert a period and a space in English, or ။ and a space in Burmese. Tap **123** or **၁၂၃** to open symbols. You can enter several digits or symbols, then press Space to return to letters.
- Double-tap English Shift for Caps Lock. Tap Shift once to return to lowercase.
- Hold Space until the keys dim, then drag left or right to move the cursor. Select text and tap Backspace once to delete the whole selection.

iOS uses its system keyboard in secure fields and in apps that require it.

## Keyboard changes in 0.1.2 (in development)

Tap the MBoard logo and choose **Haptic Feedback**. **Every Keypress** is selected by default and gives one light tap when MBoard accepts a key. Choose **Alternates Only** to feel when a held character’s alternate is ready, or **Off** for silence. On supported iPhones, feedback requires **Settings → General → Keyboard → Keyboards → MBoard → Allow Full Access**. Typing works with permission off. [Full Access and privacy](PRIVACY.md#optional-full-access-for-haptic-feedback)

The blue **abc** or **ကခ** key is beside Space. Hold the punctuation key to the left of the blue language switch until the larger smiley appears, then lift to open emoji. On English letters, hold and slide for accents, or hold and release **n** for **ñ**.

Turn on **Number Row** in the MBoard menu to type **1–0** in English or **၁–၀** in Burmese. Hold a Burmese number-row key for the English digit, such as **၂ → 2**. Letter holds give the same characters with the row on or off. For example, tap **၁ ၂ ၀ ၀** and hold **ဝ** to type **၁၂၀၀ကျပ်**. On English, manual Shift changes the digit row to punctuation. Automatic capitalization and Caps Lock keep the digits.

## Build from source

1. On a Mac with Xcode and an iOS simulator runtime installed, open `MBoard.xcodeproj`.
2. Select the **MBoard** scheme and an iPhone or iPad simulator, then choose **Product → Run**. Xcode installs the practice app and its keyboard extension together.
3. For your own iPhone or iPad, select your development team under **Signing & Capabilities** for both the **MBoard** and **Keyboard** targets. Use a unique app bundle identifier and give the extension the same prefix, for example `org.example.mboard` and `org.example.mboard.keyboard`. Select your paired device and run the app.

## Project information

- [Unreleased changes and release notes](CHANGELOG.md)
- [Contributing, running tests, and reporting typing issues](CONTRIBUTING.md)
- [Privacy and on-device storage](PRIVACY.md)
- [Support and contact](SUPPORT.md)
- [Product specification](PROJECT_SPEC.md)
- [Security reporting](SECURITY.md)
- [MIT license for MBoard’s original code](LICENSE) and [third-party notices](THIRD_PARTY_NOTICES.md)
