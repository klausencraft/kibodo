# Privacy review

Review of the code as forked from Tippwerk (commit 2e40669), 29 December 2026. It covers the app, the
keyboard, the build scripts and FluidAudio 0.18.4. It is a reading of the source, not a recording of network
traffic from an iPhone.

**Result:** nothing in the code sends typed text, learned words, the clipboard or voice recordings anywhere.

## What can reach the network

| Where | What for | What is sent |
| --- | --- | --- |
| App, "Voice Input" page | Downloads the speech model when you tap download | Requests for model files to huggingface.co, which sees your IP address |
| App, links | Opens web pages in Safari when you tap them | An ordinary page visit |
| Keyboard | Nothing | |

- The keyboard contains FluidAudio, a speech library that is able to download models. The keyboard never asks it
  to; since this review its network access is also switched off there.
- Dictation records through a hidden web page inside the keyboard. The page is part of the app and loads nothing.
  Since this review its content policy blocks every request.
- The two prebuilt libraries were checked for network functions. llama.cpp has none. FluidAudio's text library
  (NemoTextProcessing) includes the Rust standard library, which has some; the speech recognition that the
  keyboard uses never calls that library.
- iOS itself blocks a keyboard's network access while **Allow Full Access** is off. Typing and swiping work without
  it. Dictation, copy and paste, haptics and sharing settings with the app need it.

## What is stored on the iPhone

| Data | Where | When |
| --- | --- | --- |
| Learned words and which words follow each other | Keyboard's folder, or the folder shared with the app | Unless "learn words" is off. Not from fields for passwords, user names, e-mail or web addresses, one-time codes, or fields with autocorrect off |
| Personal dictionary, blocked words, settings | Shared settings | When you add them |
| Typing data (full text, for testing) | Shared folder | Off unless switched on in the developer settings; paused in password, e-mail and number fields |
| Voice log (timings, iPhone model; not what was said) | Shared folder | When dictating |
| Voice recordings | Memory only | Dropped once transcribed or cancelled |

- iOS replaces every third-party keyboard with its own in secure password fields.
- The clipboard's text is read only when you tap paste. Before that the keyboard only asks whether there is any.
- Logs written to the system contain no typed text.
- Spelling suggestions partly come from Apple's spell checker (`UITextChecker`), part of iOS.

## Changed after the review

- Learned words and typing data are kept out of iCloud and computer backups. Before, they were part of the iPhone's
  normal backup. They therefore don't move to a new iPhone by themselves: use Backup in the app. The personal
  dictionary and settings are still in the iPhone's backup.
- The keyboard's speech library is offline, and the recording page can't make requests.
- FluidAudio, llama.cpp, the LatinIME source and the downloaded models are pinned to exact contents, so a changed download fails the build.
- The setup screen claimed the keyboard has no network code. It does, inside FluidAudio; the text now says the
  keyboard never sends what you type.
- `scripts/check-privacy.sh` runs on every build and fails if our own code starts using the network.

## Still open

- Confirm on an iPhone, with a network monitor, that the keyboard makes no connections.
- Removing FluidAudio from the keyboard would remove its last network-capable code. That becomes possible if
  dictation moves to Apple's own on-device recogniser.
