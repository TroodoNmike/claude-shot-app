# ClaudeShot

A personal menu bar app: press ⌘⇧4, select an area, and send the screenshot into a Claude Code session in iTerm2.

It uses only Apple frameworks (AppKit, WebKit, Carbon hotkeys, `libproc`) and Apple's Swift compiler. There are no third-party packages.

ClaudeShot is an independent project and is not affiliated with or endorsed by Anthropic.

## Requirements

- A Mac with Apple Silicon, running macOS 13 or later
- [iTerm2](https://iterm2.com)
- [Claude Code](https://claude.com/claude-code), available as `claude` in your shell

## Build and install

```sh
make install   # Xcode Command Line Tools (for swiftc) and the signing identity
make start     # builds, signs and installs ~/Applications/ClaudeShot.app, then starts it
```

The first build runs `signing-setup.sh`, which creates a self-signed "ClaudeShot Code Signing" identity in its own keychain (`~/Library/Keychains/claudeshot-signing.keychain-db`). Its password is stored in a file only you can read, under `~/Library/Application Support/ClaudeShot/`. A stable signature means macOS keeps ClaudeShot's permissions across rebuilds.

## One-time permissions

- **Screen & System Audio Recording**: lets ClaudeShot capture the screen. macOS asks on the first capture.
- **Automation → iTerm2**: lets ClaudeShot paste into sessions. macOS asks on first use. If it was declined, ClaudeShot shows an alert with a link to the setting.
- The macOS ⌘⇧4 shortcut must be off: System Settings → Keyboard → Keyboard Shortcuts → Screenshots → untick "Save picture of selected area as a file". ClaudeShot shows an alert at launch while it is still on.

Tick **Open at Login** in the menu bar icon's menu to start it automatically.

## Use

| Key | Action |
| --- | --- |
| ⌘⇧4 | Select an area |
| ↑ ↓, or type to filter | Choose a session |
| ↵ or click | Send to the selected session |
| ⌘1 – ⌘9 | Send to that row directly |
| ⌘C | Copy to the clipboard |
| Esc, or click away | Save to the Desktop (or your screenshot folder) |

## Settings

Folders always offered for "New Claude session":

```sh
defaults write com.michalklik.claudeshot extraDirs -array "~/code/my-app"
```

## Testing the panel without capturing

```sh
open ~/Applications/ClaudeShot.app --args --panel path/to/image.png
```

Quit ClaudeShot first, because `open` passes arguments only when it launches the app.

## Layout

- `Sources/AppDelegate.swift`: menu bar item, hotkey, capture
- `Sources/SendPanel.swift`: the floating panel (a `WKWebView` showing `Resources/panel.html`)
- `Sources/Choices.swift`, `Processes.swift`, `ITerm.swift`: find Claude Code sessions
- `Sources/Actions.swift`: attach, new session, copy, save
- `Sources/SystemShortcut.swift`: warns at launch if macOS still uses ⌘⇧4
- `Sources/SettingsAlert.swift`, `PermissionAlert.swift`: alerts that link to System Settings

## License

[MIT](LICENSE)
