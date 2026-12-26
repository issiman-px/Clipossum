# Contributing

Bug reports, ideas, translations and pull requests are welcome, in English or German.

- For larger changes, please open an issue first.
- [AGENTS.md](AGENTS.md) explains the structure of the code and the decisions behind it.
- The app should stay small: no third-party dependencies, no networking, and nothing that runs while idle without
  a good reason.
- Contributions are published under the GNU General Public License 3.0, like the rest of the code.
- Add tests for new behavior. Run them in Xcode with ⌘U or with:

  ```sh
  xcodebuild -project Clipossum.xcodeproj -scheme Clipossum -destination 'platform=macOS,arch=arm64' test
  ```

- Texts live in `Clipossum/Resources/Localizable.xcstrings`. English is the source language. To add a language, open the file in Xcode
  and click the plus button.

## Making a release

1. Change `MARKETING_VERSION` in the project and update the changelog.
2. Run `Scripts/create-certificate.sh` once. Export the certificate from Keychain Access as a backup and keep it private.
3. Run `Scripts/release.sh` and upload both files from `dist` to a new GitHub release.
