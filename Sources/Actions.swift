import AppKit

/// What to do with a screenshot once a choice is made in the panel.
enum Action {
    case attach(sessionID: String)
    case newSession(dir: String)
    case copy
    case save

    /// Ctrl+V sent to the session as typed input; Claude Code reads the clipboard image on Ctrl+V.
    private static let pasteKey = "tell s to write text (ASCII character 22) newline no"

    func perform(with shot: Shot) {
        switch self {
        case .attach(let id):
            putOnClipboard(shot)
            ITerm.inSession(id, Action.pasteKey + "\nselect w\nselect t\nselect s\nactivate")
        case .newSession(let dir):
            putOnClipboard(shot)
            let command = "cd " + Action.shellQuoted(dir) + " && claude"
            if let id = ITerm.newTab(running: command) { ClaudeStartup.wait(for: id) { ITerm.inSession(id, Action.pasteKey) } }
        case .copy:
            putOnClipboard(shot)
        case .save:
            shot.moveToScreenshotFolder()
        }
    }

    private func putOnClipboard(_ shot: Shot) {
        guard let data = try? Data(contentsOf: shot.url) else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setData(data, forType: .png)
        shot.remove()
    }

    private static func shellQuoted(_ text: String) -> String {
        "'" + text.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

/// Waits until Claude Code has drawn its banner in a new session, so it is ready to take a paste.
enum ClaudeStartup {
    private static let banner = "Claude Code v"

    static func wait(for sessionID: String, attempts: Int = 40, then ready: @escaping () -> Void) {
        let screen = ITerm.inSession(sessionID, "return contents of s")?.stringValue ?? ""
        if screen.contains(banner) || attempts <= 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: ready)
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { wait(for: sessionID, attempts: attempts - 1, then: ready) }
    }
}
