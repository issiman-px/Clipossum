# Clipboard

Native clipboard history for macOS. Goals: minimal resource use, very clean Swift, modern look, keyboard first.

## Decisions
- Swift 6, default isolation `MainActor`, SwiftUI plus AppKit where needed, no third-party code. Target macOS 26.
- Not sandboxed, because pasting sends ⌘V through accessibility. `LSUIElement` app with a menu bar icon.
- English is the source language, German the translation (`Shared/Localizable.xcstrings`). Every new text needs both.
- Default shortcut ⇧⌘C. Shortcuts are configurable; Return, arrows and ⌘1 to ⌘9 are fixed.
- Return pastes if a text field has focus, otherwise it only copies. An unknown focus counts as a text field.
- Stored: text (with RTF/HTML), links, code, colours, images, files. Confidential pasteboard types are skipped.
- `PasteQueue` pastes marked clips one by one. Its global shortcut is registered only while clips are waiting.
- Text in images: `TextRecognizer` starts the app's own binary with `--recognize-text`, so that Vision's memory
  (about 90 MB) is freed after each image. The first run on a Mac can take over 30 seconds. `contents.recognized`
  is NULL until an image was examined.
- `CopyFeedback` confirms copies. From macOS 27.3 on a Mac with Dynamic Island it uses ActivityKit
  (`SystemIsland`); on any failure or older system it draws the confirmation (`NotchController`).
  Not yet tested on 27.3: whether a background app may start activities, signing without a team, silent alert sound.
- Optional encryption: fields sealed with AES-256-GCM, master key wrapped with ML-KEM-1024 in the Secure
  Enclave (`KeyVault`, `History.key`) and optionally with a `RecoveryCode`. `PRAGMA user_version` 1 marks an
  encrypted history. Kind, size, times, pin state and use count stay readable. Search decrypts row by row.
- `HistoryLock` (Touch ID or password) guards the window only. Retention runs hourly, only while a period is set.
- Only one instance runs; `-allowsMultipleInstances YES` overrides this for tests.
- No Apple Developer account: releases are signed with a self-signed certificate, so that permissions survive
  updates, and are not notarized.

## Structure
- `Clipboard/App`: start, `AppController` (connects everything), settings, windows, menus
- `Clipboard/Capture`: pasteboard polling, reading, writing, classification, images, text recognition
- `Clipboard/Storage`: `ClipStore` (actor) on a small SQLite wrapper, encryption
- `Clipboard/Shortcuts`, `Clipboard/System`: hot keys, focus detection, permissions, login item, lock
- `Clipboard/UI`: history, notch, settings, onboarding
- `Shared`: compiled into the app and the widget. `ClipboardWidget`: Dynamic Island views (macOS 27.3)
- `ClipboardTests`: Swift Testing, mirrors the folders above

## Working on it
- If Xcode is not the selected developer directory:
  `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`
- Scripts: `create-certificate.sh` (once), `build.sh`, `install.sh`, `release.sh`, `MakeIcon.swift`.
- Folders are synchronised groups, so new files need no project changes.
- To test without touching the real history:
  `open -n --env CFFIXED_USER_HOME=/tmp/somewhere Clipboard.app --args -allowsMultipleInstances YES`
- Build outside the project (`-derivedDataPath /tmp/...`) and run `lsregister -u` on the product afterwards,
  otherwise macOS lists the app several times.
- Baseline (Release): about 0.03 % CPU without input, 14 MB footprint, 27 MB after opening the history.
