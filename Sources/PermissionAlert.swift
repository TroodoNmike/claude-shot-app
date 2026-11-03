import AppKit

/// Explains, once per launch, that ClaudeShot was refused permission to control iTerm2.
enum PermissionAlert {
    private static var shown = false
    private static let settings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")!

    static func showOnce() {
        guard !shown else { return }
        shown = true
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.messageText = "ClaudeShot can't control iTerm2"
            alert.informativeText = "Turn on iTerm2 under ClaudeShot in System Settings > Privacy & Security > Automation."
            alert.addButton(withTitle: "Open Settings")
            alert.addButton(withTitle: "Later")
            NSApp.activate(ignoringOtherApps: true)
            if alert.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(settings) }
        }
    }
}
