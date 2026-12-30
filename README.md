<img src="Support/icon/AppIcon-1024.png" width="160" alt="">

# Remendo

A macOS menu bar app with small fixes for everyday annoyances.

Available in English, Portuguese and Spanish. It follows your Mac's language, and uses English for any other. To pick one just for Remendo, go to **Settings** → **General** → **Language**.

## Menu

Click the bandage icon in the menu bar. Four rings show how much CPU, GPU, memory and disk is in use, green, then orange from 75% and red from 90%. Hover one to see the number, click it to open Activity Monitor on that tab (GPU opens the CPU tab, which lists GPU use per app).

Below them, each fix has a switch, and **Keep awake** has a submenu. Click a fix's name to open its settings. **Settings** also has a General page, to choose what shows up in the menu, including each ring, and in which order, open Remendo at login, change its language and, on macOS 26, set how transparent the menu and floating windows are. The **About** page shows the version and checks for updates.

## Fixes

Each fix has its own page in the settings window. To open it, use the menu bar icon or open Remendo again from Finder or Spotlight.

### 1. Link router

When you click a link in any app, Remendo decides which browser it goes to:

1. No browser open → opens in your default browser.
2. Only one open → opens in that one.
3. More than one open, including the default → opens in the default.
4. More than one open, but not the default → opens in the one you used last.

For this to work, Remendo becomes the system "browser" and forwards each link.
Your actual default browser is stored inside Remendo (menu → **Link router** → **Default browser**).

### 2. Move between displays

⌥⌘ + arrow sends the frontmost window to the neighboring display in that direction.
A maximized window stays maximized; others keep their size and relative position on the display.
Change the shortcuts in menu → **Move between displays**.

It needs the Accessibility permission, which Remendo asks for on first use.
The permission is tied to the signing certificate (see [Signing](#signing)).

### 3. Clipboard history

⌃⌘V opens a panel with the last 20 texts and images you copied, each with the app, window and time it came from.

| Key | Does |
| --- | --- |
| ↑ ↓ | choose a copy |
| O | paste |
| P | paste as plain text (texts only) |
| F | pin or unpin |
| ⌫ | remove from history |
| Tab, then ↩ | choose one of these actions and run it |
| 1–9 | paste one of the first nine right away |
| S | search the text, app or window |
| Esc | leave the search, or close |

Change the shortcut or turn it off in menu → **Clipboard history**.

Pinned copies stay at the top, keep their number and are never pushed out. They are saved to disk, unencrypted, in `~/Library/Application Support/Remendo`.

Everything else lives only in memory: quitting Remendo erases it. Above 200 MB, the oldest copies go first. Files and passwords marked as private (as password managers do) are skipped.

Pasting needs the Accessibility permission. Without it, your choice is copied and you paste it with ⌘V.

### 4. Keep awake

Your Mac keeps running with the lid closed, even on battery and without an external display. Use it to reach an app on your Mac from your phone, for example.

Start a session for 1, 4 or 8 hours, or until you turn it off, from the menu or in **Settings** → **Keep awake**.
Pick another duration during a session to switch to it, counting from that moment.
The display can still turn off and the Mac can still lock.

> [!WARNING]
> Don't leave a session running in a backpack or anywhere without ventilation. The Mac keeps producing heat and can overheat.

A session ends by itself, and the settings page shows why, when:

- the time is up;
- the battery reaches the limit (20% by default) with the charger unplugged;
- macOS reports a critical temperature;
- you or another app put the Mac to sleep.

Normal sleep comes back when the session ends or when you quit Remendo. If Remendo crashes or is force quit, lid sleep stays off until you open it again or restart the Mac. Sessions never restart on their own.

macOS has a single switch for lid sleep, shared by every app and impossible to read. Another app that uses it, like AlDente, can put the Mac to sleep during a session, and ending a session also turns off what that app had set.

### 5. Keyboard cleaning

Locks the keyboard so you can wipe it without typing anything. Turn it on in the menu and a small window shows the time left.

It ends when you click **Unlock** or after 2 minutes. Change the limit in menu → **Keyboard cleaning**. It also ends if the Mac sleeps, the screen locks or Remendo quits. If an app starts protecting what you type, as password fields do, it ends early and tells you why.

The power button and Touch ID keep working. It needs the Accessibility permission, which Remendo asks for on first use.

## Install

**You need:** a Mac with Apple Silicon and macOS 13 or later.

1. **Download** [Remendo.pkg](https://github.com/GustavoMelloGit/Remendo/releases/latest/download/Remendo.pkg).
2. **Open it.** macOS says it was *Not Opened*. Click **Done**, not *Move to Trash*.
3. **Allow it** in System Settings → Privacy & Security → **Open Anyway**.
4. **Follow the installer.** Remendo opens by itself at the end, as a bandage icon in the menu bar.

> [!NOTE]
> macOS blocks the installer because it isn't notarized by Apple. You only do this once: updates come through the app.

### Turn on the link router

1. Click the bandage icon → **Link router**.
2. Check that **Default browser** shows the browser you normally use.
3. Click **Set** and confirm both macOS dialogs.

To undo: System Settings → Desktop & Dock → Default web browser.

### Turn on window moving

1. Press ⌥⌘ + arrow.
2. Allow Remendo under Accessibility when macOS asks.

### Install from source

```bash
./build.sh install
```

## Updates

The app updates itself through [Sparkle](https://sparkle-project.org), reading `appcast.xml` from the latest release.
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

## Structure

```
Sources/Remendo/
├── RemendoApp.swift          entry point
├── AppDelegate.swift         menu bar icon and incoming links
├── Core/
│   ├── Fix.swift               fix protocol + ActionMenuItem
│   ├── SettingsWindow.swift    settings window (sidebar with the fixes, General and About)
│   ├── SettingsHeader.swift    icon, name and summary at the top of a page
│   ├── GeneralSettingsView.swift  General page
│   ├── AboutSettingsView.swift  About page: version, update check and project link
│   ├── AppLanguage.swift       language of the app: the Mac's or a chosen one
│   ├── LaunchAtLogin.swift     opens Remendo at login
│   ├── Relauncher.swift        quits and opens Remendo again
│   ├── ActivityMonitor.swift   opens Activity Monitor on a tab
│   ├── Panel/                  what the menu bar icon opens
│   │   ├── PanelMenu.swift       the menu: meters, one row per fix, footer
│   │   ├── PanelArrangement.swift  order and hidden items
│   │   ├── PanelRows.swift       rows and footer
│   │   └── Meters.swift          CPU, GPU, memory and disk rings
│   ├── Glass.swift             glass background and its transparency
│   ├── ResourceUsage.swift     reads CPU, GPU, memory and disk use
│   ├── KeyboardBlocker.swift   swallows every key
│   ├── Settings.swift          preferences (UserDefaults)
│   ├── Caption.swift           title + explanation, used in the settings pages
│   ├── PermissionNotice.swift  warning shown while a macOS permission is missing
│   ├── Shortcut.swift          keyboard shortcut (key + modifiers)
│   ├── ShortcutRecorder.swift  button that records a shortcut
│   ├── HotKeys.swift           global shortcuts (Carbon)
│   ├── FileStore.swift         files saved to disk
│   ├── Clipboard.swift         watches, writes and pastes the clipboard
│   ├── SleepBlocker.swift      blocks sleep, including with the lid closed
│   ├── PowerSource.swift       charger or battery, and its charge
│   ├── Accessibility.swift     Accessibility permission
│   ├── AXWindow.swift          reads and moves windows of other apps
│   └── Updater.swift           auto update (Sparkle)
└── Fixes/
    ├── LinkRouter/
    │   ├── BrowserCatalog.swift          installed browsers
    │   ├── BrowserActivityTracker.swift  which one was used last
    │   ├── RoutingRule.swift             the decision rule
    │   ├── LinkRouterSettingsView.swift  settings page
    │   └── LinkRouterFix.swift           ties it all together
    ├── WindowMover/
    │   ├── ScreenRule.swift              neighboring display and where the window lands on it
    │   ├── WindowMoverSettingsView.swift settings page
    │   └── WindowMoverFix.swift          ties it all together
    ├── ClipboardHistory/
    │   ├── Clip.swift                         a copied text or image
    │   ├── ClipboardHistoryRule.swift         what is kept and what the search finds
    │   ├── PinnedClips.swift                  pinned copies, saved to disk
    │   ├── HistoryBrowser.swift               selection, search and keys of the panel
    │   ├── HistoryPanel.swift                 floating window
    │   ├── HistoryPanelView.swift             what the panel shows
    │   ├── ClipboardHistorySettingsView.swift settings page
    │   └── ClipboardHistoryFix.swift          ties it all together
    ├── KeepAwake/
    │   ├── KeepAwakeRule.swift         session states and when it ends
    │   ├── KeepAwakeController.swift   runs the session
    │   ├── KeepAwakeSettingsView.swift settings page
    │   └── KeepAwakeFix.swift          ties it all together
    └── KeyboardCleaning/
        ├── KeyboardCleaningRule.swift         cleaning states and transitions
        ├── CleaningController.swift           locks, counts and unlocks
        ├── CleaningPanel.swift                floating window with the time left
        ├── KeyboardCleaningSettingsView.swift settings page
        └── KeyboardCleaningFix.swift          ties it all together
Tests/RemendoTests/           rule tests (Swift Testing)
Support/Info.plist            registers http/https
Support/{pt,es}.lproj/        Portuguese and Spanish translations (English is in the code)
Support/installer/            installer screens and scripts
build.sh                      builds Remendo.app
scripts/package-installer.sh  builds Remendo.pkg
scripts/release.sh            publishes a release from this Mac
scripts/test.sh               runs the tests, with or without Xcode
scripts/package-release.sh    pkg + signed zip + appcast.xml (used by semantic-release)
.releaserc.json               semantic-release config
```
