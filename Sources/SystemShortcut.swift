import Carbon

/// Checks the shortcuts macOS keeps for itself. Registering the same hotkey succeeds even when macOS also uses it,
/// and then macOS takes the screenshot and ClaudeShot's own capture quits without an image.
enum SystemShortcut {
    static let alertTitle = "macOS is still using ⌘⇧4"
    static let alertText = """
        Screenshots go straight to your screenshot folder until you turn off the macOS shortcut.

        In System Settings > Keyboard > Keyboard Shortcuts > Screenshots, untick \
        “Save picture of selected area as a file”.
        """

    static func isEnabled(keyCode: Int, modifiers: Int) -> Bool {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr,
              let shortcuts = list?.takeRetainedValue() as? [[String: Any]] else { return false }
        return shortcuts.contains {
            $0[kHISymbolicHotKeyCode as String] as? Int == keyCode
                && $0[kHISymbolicHotKeyModifiers as String] as? Int == modifiers
                && $0[kHISymbolicHotKeyEnabled as String] as? Bool == true
        }
    }

    static func warnIfEnabled(keyCode: Int, modifiers: Int) {
        guard isEnabled(keyCode: keyCode, modifiers: modifiers) else { return }
        SettingsAlert.show(alertTitle, alertText, opening: "com.apple.Keyboard-Settings.extension")
    }
}
