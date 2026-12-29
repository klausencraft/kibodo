<div align="center">

<img src="art/readme/icon.png" width="96" alt="Tippwerk app icon">

# Tippwerk

**The iOS keyboard that keeps your words on your iPhone.**

Autocorrect, swipe typing and voice input with on-device AI.<br>
Free, open source and without ads.

[**Try it in your browser**](https://tippwerk.github.io/#demo) · [Website](https://tippwerk.github.io) · [Features](guide/FEATURES.md) · [Build it](guide/BUILDING.md)

<img src="art/readme/hero.png" width="100%" alt="Tippwerk correcting “tomorrwo” to “tomorrow”, with two more colour themes behind it"><br><br>

</div>

<table>
  <tr>
    <td width="33%" valign="top">
      <img src="art/readme/autocorrect.png" alt="German autocorrect suggests “morgen” for “mprgen”"><br>
      <b>Smart autocorrect</b><br>
      Reads the whole sentence, not just the word.
    </td>
    <td width="33%" valign="top">
      <img src="art/readme/swipe.png" alt="Orange swipe trail across the keys"><br>
      <b>Swipe typing</b><br>
      Glide across the letters to write a word.
    </td>
    <td width="33%" valign="top">
      <img src="art/readme/themes.png" alt="The keyboard in four colour themes"><br>
      <b>Themes</b><br>
      Pick one or design and share your own.
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <img src="art/readme/emoji.png" alt="Emoji panel with search and categories"><br>
      <b>Emoji search</b><br>
      Describe the emoji you are looking for.
    </td>
    <td width="33%" valign="top">
      <img src="art/readme/editing.png" alt="Text editing panel with cursor keys, copy, cut and paste"><br>
      <b>Text editing</b><br>
      Move the cursor, copy, paste, undo and redo.
    </td>
    <td width="33%" valign="top">
      <img src="art/readme/one-handed.png" alt="One-handed keyboard moved to the right edge"><br>
      <b>One-handed mode</b><br>
      Or split and resized to fit your hands.
    </td>
  </tr>
</table>

Swipe left on backspace to delete, and back to restore. Voice input runs offline too, after a
one-time model download (iOS 26 or later).

**Languages:** German, English, Spanish, French, Italian, Portuguese (BR), Romanian and Russian. German has its
own language model, trained for this project.

## Privacy

Neither the app's nor the keyboard's own code sends anything (`scripts/check-privacy.sh` checks this on
every build). The app only goes online to download the optional speech model from Hugging Face. The speech
library linked into the keyboard could download models too; that is switched off there. Learned words are
kept out of iCloud and computer backups. **Allow Full Access** is needed for copy and paste, haptics and voice input; what you type
still never leaves the device.

## Get started

You need a Mac with Xcode 26, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and an Apple
Developer account (a free one works).

```sh
git clone https://github.com/tippwerk/tippwerk-app.git && cd tippwerk-app
cp Config/Local.example.xcconfig Config/Local.xcconfig   # your team ID + bundle ID
scripts/fetch-deps.sh
xcodegen generate && open Tippwerk.xcodeproj
```

Run it on your iPhone, then follow the setup in the app. The [build guide](guide/BUILDING.md) covers
sideloading, the AI models and the project structure.

## Credits

Built on [AOSP LatinIME](https://android.googlesource.com/platform/packages/inputmethods/LatinIME),
[llama.cpp](https://github.com/ggml-org/llama.cpp) and open data. See [all credits](guide/CREDITS.md).

Licensed under the [Apache License 2.0](LICENSE.md).

## Releasing to TestFlight

`ptf` from [@klausencraft/scripts](https://github.com/klausencraft/scripts#testflight) reads
`testflight.conf`. It needs `xcodegen`. Once, by hand: register the App Group `group.app.kibodo`, turn
it on for the App IDs `app.kibodo` and `app.kibodo.keyboard`, and create the app in App Store Connect.
Then `ptf --dry-run`, and `ptf` on a clean `main`.
