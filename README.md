<div align="center">

<img src="docs/images/icon.png" width="144" alt="Clipossum">

# Clipossum

**The light, private clipboard manager for macOS.**

Like an opossum, it keeps everything you pick up in its pouch.

Free and open source · native Swift · about 14 MB of memory · no dependencies · no network access

[Download](https://github.com/issiman-px/clipossum/releases/latest) · [Website](https://issiman-px.github.io/clipossum/) · [Deutsch](README.de.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

</div>

![The history window with a list of clips and a preview](docs/images/history-en.jpg)

Clipossum is a clipboard history for the Mac and a native alternative to apps like Maccy. Copy as usual. Press <kbd>⇧</kbd><kbd>⌘</kbd><kbd>C</kbd> to see everything you copied, type to search and press
<kbd>↩</kbd> to paste.

## Features

- **Everything you copy:** text with formatting, links, code, colors, images and files.
- **Text in images:** search finds screenshots by the words in them. Recognition happens on your Mac.
- **Find clips by app:** pick an app, press <kbd>⌘F</kbd> on a clip, or type `@safari invoice`.
- **Paste several clips in order:** mark them once, then fill in a form field by field.
- **Knows where you are:** pastes into the active text field, or only copies if there is none.
- **Confirmation at the notch:** a short animation at the notch or Dynamic Island shows what was copied and from which app.

  ![The confirmation shows the app icon and the copied text](docs/images/confirmation-en.jpg)

- **Keyboard first:** every action has a shortcut, and you can change them.
- **English and German.**

![Only clips copied from Safari](docs/images/app-filter-en.jpg)

![Searching for "invoice" finds a picture of a receipt](docs/images/image-text-en.jpg)

## Install

Requires macOS 26 or later.

1. Download the ZIP file from the [latest release](https://github.com/issiman-px/clipossum/releases/latest), open it and move **Clipossum** to your
   Applications folder.
2. Open it. macOS says that it cannot verify the app, because this free project does not pay for Apple's
   notarization.
3. Go to **System Settings › Privacy & Security**, scroll down and click **Open Anyway**. You only need to do this once
   per download.

To check your download, compare the result of `shasum -a 256 Clipossum-*.zip` with the checksum file of the release.

Prefer not to trust a stranger's build? [Build it yourself](#build-it-yourself). That also avoids the warning.

### Permissions

| Permission | Why | Required |
| --- | --- | --- |
| Accessibility | Pastes for you by pressing ⌘V and checks whether a text field is active | No, without it clips are only copied |
| Clipboard | macOS may ask when an app reads what you copied | Yes |

## Shortcuts

| Keys | Action |
| --- | --- |
| <kbd>⇧⌘C</kbd> | Open the history |
| <kbd>↩</kbd> | Paste, or copy if no text field is active |
| <kbd>⌘1</kbd> to <kbd>⌘9</kbd> | Use one of the first nine clips |
| <kbd>⌥↩</kbd> | Paste as plain text; for images, paste the text in them |
| <kbd>⌘↩</kbd> | Copy only |
| <kbd>⌘E</kbd> or <kbd>⌘</kbd> click | Add to the queue |
| <kbd>⌃⌘V</kbd> | Paste the next clip in the queue |
| <kbd>⌘F</kbd> | Only clips from the app of the selected clip, or all again |
| <kbd>⌘P</kbd> | Pin |
| <kbd>⌘⌫</kbd>, <kbd>⌘Z</kbd> | Delete, restore |
| <kbd>⇥</kbd> | Next filter |
| `@name` | Search only in apps with this name |

<kbd>⌃⌘V</kbd> is only taken while clips are waiting in the queue.

![Three clips marked with numbers for pasting in order](docs/images/queue-en.jpg)

## Privacy

Clipossum contains no networking code and collects nothing. The history is stored in
`~/Library/Application Support/Clipossum`. Content that password managers mark as confidential is skipped, and you can
exclude any app.

These options are off until you turn them on:

- **Touch ID or password** before the history opens.
- **Automatic deletion** after 1, 7, 30 or 90 days without use. Pinned clips stay.
- **Encryption** with AES-256-GCM. The key is protected with ML-KEM-1024, a post-quantum method standardized by NIST, and
  bound to the Secure Enclave of your Mac.
- **Recovery code** to open an encrypted history on another Mac.

What encryption does not do:

- The type, size and time of clips, their pinned state and how often you used them stay readable.
- It protects copied files and backups. It does not reliably stop malware that already runs in your user account.
- The Touch ID option guards the window, not the files. Combine it with encryption.
- The code has not been audited independently.

## Resource use

Measured with the release build on a MacBook Pro with M5 Pro and macOS 27.3:

| State | Memory | CPU |
| --- | --- | --- |
| Waiting in the background | 14 MB | about 0.03 % |
| After showing a confirmation | 18 MB | |
| After opening the history | 27 MB | |

Text recognition needs about 90 MB. It therefore runs in a separate process that exits after each image, usually within
a fraction of a second. Only the very first image can take up to a minute, because macOS prepares its model.

## Good to know

- macOS 26 and later include a simple clipboard history in Spotlight. If that is all you need, you do not need this app.
- The confirmation is drawn by the app. The system's own Dynamic Island only accepts new activities from apps in the
  foreground, so using it would mean showing something there all the time.
- There are no automatic updates. Choose **Watch › Custom › Releases** on GitHub to hear about new versions.

## Build it yourself

Requires Xcode 27.3 or later.

```sh
git clone https://github.com/issiman-px/clipossum.git
cd clipossum
Scripts/create-certificate.sh   # optional, keeps permissions across updates
Scripts/install.sh
```

To uninstall, quit the app and delete it from Applications along with `~/Library/Application Support/Clipossum`.

## License

[GNU General Public License 3.0](LICENSE). You may use, study, change and share Clipossum. If you distribute a changed
version, you must keep the copyright notice, mark your changes and publish your source code under the same license.

The license covers the code, not the name "Clipossum" or its icon. Please choose your own for a modified version.
