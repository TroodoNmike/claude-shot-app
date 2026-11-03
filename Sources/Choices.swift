import Foundation

/// A row in the panel: an existing Claude Code session, or a folder to start a new one in.
struct Choice: Encodable {
    enum Kind: String, Encodable { case attach, new }

    let action: Kind
    let title: String
    let place: String
    var sid: String?
    var dir: String?
    var current = false
}

enum Choices {
    static func build(extraDirs: [String]) -> [Choice] {
        let sessions = claudeSessions()
        let attach = sessions.map { session in
            Choice(action: .attach, title: title(of: session.terminal), place: tilde(session.dir),
                   sid: session.terminal.id, current: session.current)
        }
        var dirs = sessions.map(\.dir) + extraDirs.map { ($0 as NSString).expandingTildeInPath }
        if dirs.isEmpty { dirs = [NSHomeDirectory()] }
        let new = unique(dirs).map { Choice(action: .new, title: "New Claude session", place: tilde($0), dir: $0) }
        return attach + new
    }

    private struct ClaudeSession {
        let terminal: TerminalSession
        let dir: String
        let current: Bool
    }

    private static func claudeSessions() -> [ClaudeSession] {
        guard ITerm.isRunning else { return [] }
        let current = ITerm.currentSessionID()
        let claude = Processes.claudeByTerminal()
        let found = ITerm.sessions().compactMap { terminal -> ClaudeSession? in
            guard let device = Processes.deviceNumber(ofTerminal: terminal.tty), let pid = claude[device] else { return nil }
            let dir = Processes.workingDirectory(of: pid) ?? NSHomeDirectory()
            return ClaudeSession(terminal: terminal, dir: dir, current: terminal.id == current)
        }
        return found.filter(\.current) + found.filter { !$0.current }
    }

    private static func title(of terminal: TerminalSession) -> String {
        terminal.name.replacingOccurrences(of: #" \(claude\)$"#, with: "", options: .regularExpression)
    }

    private static func tilde(_ path: String) -> String {
        (path as NSString).abbreviatingWithTildeInPath
    }

    private static func unique(_ paths: [String]) -> [String] {
        var seen = Set<String>()
        return paths.filter { seen.insert($0).inserted }
    }
}
