import AppKit

/// An alert about something to change in System Settings, with a button that opens the right pane.
enum SettingsAlert {
    static func show(_ title: String, _ text: String, opening pane: String) {
        DispatchQueue.main.async {
            let alert = make(title, text)
            NSApp.activate(ignoringOtherApps: true)
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            if let url = URL(string: "x-apple.systempreferences:" + pane) { NSWorkspace.shared.open(url) }
        }
    }

    static func make(_ title: String, _ text: String) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        alert.addButton(withTitle: "Open Settings")
        alert.addButton(withTitle: "Later")
        return alert
    }
}
