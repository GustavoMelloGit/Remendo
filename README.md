<img src="Support/icon/AppIcon-1024.png" width="160" alt="">

# Remendo

A macOS menu bar app with small fixes for everyday annoyances.

- [**Link router**](#link-router): opens each link in the browser you're using.
- [**Move between displays**](#move-between-displays): sends a window to another display with a shortcut.
- [**Clipboard history**](#clipboard-history): brings back the last 20 texts and images you copied.
- [**Keep awake**](#keep-awake): keeps the Mac running with the lid closed.
- [**Keyboard cleaning**](#keyboard-cleaning): locks the keyboard while you wipe it.

The menu also shows CPU, GPU, memory and disk use. You choose what appears in it and in which order.

Available in English, Portuguese and Spanish.

## Install

**You need:** a Mac with Apple Silicon and macOS 13 or later.

1. **Download** [Remendo.pkg](https://github.com/GustavoMelloGit/Remendo/releases/latest/download/Remendo.pkg).
2. **Open it.** macOS says it was *Not Opened*. Click **Done**, not *Move to Trash*.
3. **Allow it** in System Settings → Privacy & Security → **Open Anyway**.
4. **Follow the installer.** Remendo opens by itself at the end, as a bandage icon in the menu bar.

> [!NOTE]
> macOS blocks the installer because it isn't notarized by Apple. You only do this once: updates come through the app.

## Fixes

Turn each fix on or off in the menu. Click its name to open its settings.

Moving windows, pasting from the history and cleaning the keyboard need the Accessibility permission.

### Link router

When you click a link in any app, Remendo decides which browser it goes to:

1. No browser open → opens in your default browser.
2. Only one open → opens in that one.
3. More than one open, including the default → opens in the default.
4. More than one open, but not the default → opens in the one you used last.

For this to work, Remendo becomes the system "browser" and forwards each link. To set it up:

1. Click the bandage icon → **Link router**.
2. Check that **Default browser** shows the browser you normally use.
3. Click **Set** and confirm both macOS dialogs.

To undo: System Settings → Desktop & Dock → Default web browser.

### Move between displays

⌥⌘ + arrow sends the frontmost window to the neighboring display in that direction.
A maximized window stays maximized; others keep their size and relative position on the display.

### Clipboard history

⌃⌘V opens a panel with the last 20 texts and images you copied, each with the app, window and time it came from.

| Key | Does |
| --- | --- |
| ↑ ↓ | choose a copy |
| O | paste |
| P | paste as plain text (texts only) |
| F | pin or unpin |
| ⌫ | remove from history |
| 1–9 | paste one of the first nine right away |
| S | search the text, app or window |
| Esc | leave the search, or close |

Pinned copies are never pushed out. They are saved to disk, unencrypted, in `~/Library/Application Support/Remendo`.

Everything else lives only in memory: quitting Remendo erases it. Files and passwords marked as private (as password managers do) are skipped.

### Keep awake

Your Mac keeps running with the lid closed, even on battery and without an external display. Use it to reach an app on your Mac from your phone, for example.

Start a session for 1, 4 or 8 hours, or until you turn it off. The display can still turn off and the Mac can still lock.

> [!WARNING]
> Don't leave a session running in a backpack or anywhere without ventilation. The Mac keeps producing heat and can overheat.

A session also ends by itself when the battery reaches the limit (20% by default) with the charger unplugged, when macOS reports a critical temperature, or when you or another app put the Mac to sleep.

If Remendo crashes or is force quit, lid sleep stays off until you open it again or restart the Mac.

macOS has a single switch for lid sleep, shared by every app. Another app that uses it, like AlDente, can put the Mac to sleep during a session, and ending a session also turns off what that app had set.

### Keyboard cleaning

Locks the keyboard so you can wipe it without typing anything. A small window shows the time left.

It ends when you click **Unlock** or after 2 minutes, a limit you can change. The power button and Touch ID keep working.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) to build from source, add a fix or publish a release.

## License

[MIT](LICENSE)
