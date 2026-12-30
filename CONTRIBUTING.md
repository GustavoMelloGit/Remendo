# Contributing

## Build and install

```bash
./build.sh install
```

Without the `Remendo` certificate, see [Signing](#signing).

## Structure

- `Sources/Remendo/Core/`: what the fixes share, such as shortcuts, permissions, the menu and the settings window.
- `Sources/Remendo/Fixes/`: one folder per fix. The decision logic is in `<Name>Rule.swift` and `<Name>Fix.swift` ties it all together.
- `Tests/RemendoTests/`: rule tests (Swift Testing).
- `Support/`: `Info.plist`, translations, icon and installer.

The [glossary](GLOSSARY.md) defines the project's terms, in Portuguese.

## Adding a new fix

1. Create a folder in `Sources/Remendo/Fixes/<FixName>/`.
2. Write a class that conforms to `Fix` (`Sources/Remendo/Core/Fix.swift`).
   `settingsView()` returns the sections (`Section`) of the fix's page in the settings window.
3. Register it in `AppDelegate.fixes`. It gets a row in the menu and a page in the sidebar.
   Its `id` is saved in the preferences, so never change it.
4. Decision logic goes in a `<Name>Rule.swift` without AppKit, with tests in `Tests/RemendoTests/`.
5. `panelControl()` says what the row has: a switch or a submenu. To undo something when the app quits, use `stop()`.
6. Write the interface text in English and add the Portuguese and Spanish translations to `Support/pt.lproj/Localizable.strings` and `Support/es.lproj/Localizable.strings`.
   SwiftUI literals are translated automatically; anywhere else, use `String(localized:)`. Without a translation, the English text shows up.

## Tests

```bash
scripts/test.sh
```

`scripts/release.sh` runs them before each release.

## Resource limits

```bash
./build.sh && scripts/check-footprint.sh
```

Measures CPU, wakeups, memory and app size with Remendo idle and the menu closed, and fails if any of them is over the limits at the top of the script.
It takes about 40 seconds and runs on separate copies, so the installed app keeps running. A release over the limit isn't published.

## Releases

Releases are published from a Mac, on an up-to-date `main`:

```bash
scripts/release.sh            # test, build, sign and publish
scripts/release.sh --dry-run  # only show the version and the notes
```

The version comes from the commit types, through semantic-release:

- `fix: ...` → patch (0.2.1 → 0.2.2)
- `feat: ...` → minor (0.2.1 → 0.3.0)
- `feat!: ...` or `BREAKING CHANGE:` in the body → major (0.2.1 → 1.0.0)

Other types (`chore:`, `docs:`, `refactor:`...) don't trigger a release.

It needs Node.js, `gh` logged in, and two items in the Keychain. The script checks both before building:

- The `Remendo` certificate: open the `.p12` to import it.
- The EdDSA key that signs the updates: `.build/artifacts/sparkle/Sparkle/bin/generate_keys --account remendo -f <file>`.

## Signing

The app is signed with the self-signed `Remendo` certificate from the Keychain.
macOS ties the Accessibility permission to this certificate, so it survives builds and updates.

- Without the certificate in the Keychain, `build.sh` signs ad hoc and the permission is lost on every build: remove Remendo from the list (−) and allow it again. A release build fails instead.
- Changing the certificate revokes the permission for every user once. Sparkle accepts the change because the EdDSA key stays the same; changing both at once breaks updates.
