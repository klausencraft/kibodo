# Features

## Typing

- Autocorrect in three strengths. Like iOS, backspace right after a correction removes only the
  space and offers what you typed first in the strip; tapping it undoes the correction and
  learns the word.
- German autocorrect with a language model: it reads the letters you typed in context and names
  the word you meant, including the keys next to each touch. It also fixes real-word slips
  ("ist win" → "ein"), missing or mis-hit spaces ("ichbin" → "ich bin") and noun capitals
  ("das essen" → "Essen"). Correct words at the start of a text and words of other enabled
  languages stay as typed.
- Three suggestions above the keys, with whole-word completions while typing and next-word
  predictions from the language model and your own word sequences. Long-press a suggestion to
  block the word.
- Learns new words and word pairs per language (a word you keep counts after its second use).
  Browse, search, forget or block learned words in the app. Personal dictionary and per-language
  shortcuts.
- Swipe typing: a layout-independent neural decoder (Core ML, trained on the open
  swipe.futo.org data set) with an elastic-matching decoder as fallback.
- Voice input on the device with NVIDIA Parakeet TDT v3 (optional ~470 MB download; iOS 26 or
  later, needs Full Access). The keyboard records with the app's microphone permission and
  transcribes in place, without switching apps. The keys stay usable while you dictate: a coloured
  border circles the microphone key (tap it to stop), the text appears as you speak, and what you said goes in before what you type.
- Spelling help per language: ue/oe/ae → ü/ö/ä and ss → ß (German), never auto-correcting typed
  accents away, and adding missing accents even when the word without them exists in another
  enabled language ("fur" → "für").
- Search fields and fields without auto-capitalisation stay in lower case.
- Auto-capitalisation, double-space period, smart punctuation spacing, keys likely to come next
  grow slightly ("smart hit zone"), word styles (bold, italic, script, fraktur, …) using Unicode
  letters.

## Languages and layouts

- Dictionaries for German, English, Spanish, French, Italian, Portuguese (BR), Romanian and Russian, with a
  modern extended German dictionary (1.34 M words). Language models for German (own) and English
  (DistilGPT-2). Multilingual typing is optional; "Mix languages in a sentence" ranks all enabled languages equally.
- Per-language layouts: QWERTZ, QWERTY, AZERTY, Dvorak, Colemak, Colemak-DH and Workman.
  Long-press offers the accents (English and Romanian as on the iOS keyboard); digits, symbols and
  quick actions can be added under Long Press → Key mapping.
- Laid out like the iOS keyboard: 123, language key, emoji, space and return in the bottom row,
  its own rows for email, URL, Twitter and web search fields, and the currency of the keyboard
  language on the symbol pages.
- Number and decimal pads like the iOS ones. The return key follows the text field like the iOS
  keyboard (→ go, › next, ↑ send, ✓ done, search).
- Import your own dictionaries and GGUF language models, plus additional dictionaries per
  language next to the main one.

## Keyboard

- Emoji panel laid out like the iOS emoji keyboard: categories, recents, skin tones and search
  with keywords in all bundled languages.
- Action bar: text editing (cursor by character, word and line; copy, cut, paste), undo/redo, keyboard modes,
  resize, language switch, word styles, theme picker, arrow keys, settings. You choose which
  actions appear.
- Normal, one-handed and split keyboard (per orientation); resize by dragging in the keyboard
  or in the app.
- Space-bar cursor control (slide or hold), a language key to switch language, swipe delete (swipe back
  or tap ↺ in the suggestions to restore), swipe down on the suggestions to hide the keyboard. In login fields an AutoFill chip switches to the system
  keyboard.
- Themes: System (like iOS, the default), Kibodo (graphite and signal orange), Mint (green-black
  and mint), Black, Catppuccin and more. Optionally the return key in the accent colour in every
  field. Key previews, haptics and sounds.
- Custom themes: an editor for every key, label and accent colour (light and dark variant, live
  preview); themes can be shared as files and imported.

## App

- Setup wizard and settings with search: languages, layouts, typing, swipe, predictions, voice,
  actions, theme.
- Full backup and restore in one file: settings, personal dictionary, blocked words, custom
  themes, learned words and imported dictionaries.
- Test fields for every keyboard and content type, and a performance page with timings measured
  in the keyboard.
- Optional typing log (off by default, stays on the device unless you export it) to measure and
  improve autocorrect on real typing.
- UI in German and English.
- Free, no in-app purchases, no locked features.

## iOS limitations

Third-party keyboards on iOS cannot:
- appear in password fields or show Password AutoFill;
- insert images, stickers or Genmoji;
- use "Select All";
- change the globe/dictation bar below the keyboard.

Reading the clipboard, copy/cut, haptics, voice input and learned-word backups need **Allow Full
Access**. Even with Full Access, nothing leaves the device.
