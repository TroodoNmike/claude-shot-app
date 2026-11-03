import AppKit

struct TerminalSession {
    let id: String
    let tty: String
    let name: String
}

/// Talks to iTerm2 through its AppleScript interface.
enum ITerm {
    static let bundleID = "com.googlecode.iterm2"

    static var isRunning: Bool {
        !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    static func currentSessionID() -> String? {
        run(#"tell application "iTerm2" to return unique id of current session of current window"#)?.stringValue
    }

    static func sessions() -> [TerminalSession] {
        let script = #"tell application "iTerm2" to return {unique id, tty, name} of every session of every tab of every window"#
        guard let result = run(script), result.numberOfItems == 3 else { return [] }
        let columns = (1...3).map { leaves(of: result.atIndex($0)!) }
        guard columns[0].count == columns[1].count, columns[0].count == columns[2].count else { return [] }
        return columns[0].indices.map { TerminalSession(id: columns[0][$0], tty: columns[1][$0], name: columns[2][$0]) }
    }

    /// Runs `body` inside a `tell` block where `w`, `t` and `s` are the window, tab and session with this id.
    @discardableResult
    static func inSession(_ id: String, _ body: String) -> NSAppleEventDescriptor? {
        run("""
            tell application "iTerm2"
              repeat with w in windows
                repeat with t in tabs of w
                  repeat with s in sessions of t
                    if unique id of s is \(quoted(id)) then
                      \(body)
                    end if
                  end repeat
                end repeat
              end repeat
            end tell
            """)
    }

    /// Opens a new tab (or window), types `command` into it and returns the new session's id.
    static func newTab(running command: String) -> String? {
        run("""
            tell application "iTerm2"
              activate
              if (count of windows) is 0 then
                set s to current session of (create window with default profile)
              else
                tell current window to set s to current session of (create tab with default profile)
              end if
              tell s to write text \(quoted(command))
              return unique id of s
            end tell
            """)?.stringValue
    }

    static func quoted(_ text: String) -> String {
        "\"" + text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"") + "\""
    }

    @discardableResult
    private static func run(_ source: String) -> NSAppleEventDescriptor? {
        var error: NSDictionary?
        let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
        if let error {
            NSLog("ClaudeShot: AppleScript error %@", error)
            if error[NSAppleScript.errorNumber] as? Int == -1743 { PermissionAlert.showOnce() }
        }
        return result
    }

    private static func leaves(of descriptor: NSAppleEventDescriptor) -> [String] {
        guard descriptor.descriptorType == typeAEList else { return [descriptor.stringValue ?? ""] }
        guard descriptor.numberOfItems > 0 else { return [] }
        return (1...descriptor.numberOfItems).flatMap { leaves(of: descriptor.atIndex($0)!) }
    }
}
