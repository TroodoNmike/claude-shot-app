import AppKit
import WebKit

private final class KeyPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

/// Forwards script messages so the web view's controller does not keep the panel alive.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?

    init(_ target: WKScriptMessageHandler) {
        self.target = target
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(controller, didReceive: message)
    }
}

private struct Payload: Encodable {
    let dark: Bool
    let choices: [Choice]
    let shot: ShotInfo
}

/// The floating "send screenshot to…" panel. Esc or clicking away saves the screenshot instead.
final class SendPanel: NSObject, WKScriptMessageHandler, NSWindowDelegate {
    private static let handlerName = "claudeShot"
    private static let margin = 28.0, width = 800.0, row = 38.0, section = 30.0, chrome = 110.0

    private let shot: Shot
    private let onClose: () -> Void
    private var window: KeyPanel?
    private var finished = false
    private var wasKey = false

    init(shot: Shot, onClose: @escaping () -> Void) {
        self.shot = shot
        self.onClose = onClose
    }

    func show() {
        let frame = SendPanel.frame(for: shot.choices)
        let window = KeyPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .modalPanel
        window.isFloatingPanel = true
        window.hidesOnDeactivate = false
        window.becomesKeyOnlyIfNeeded = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        window.isReleasedWhenClosed = false
        window.contentView = makeWebView(size: frame.size)
        window.delegate = self
        self.window = window
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(window.contentView)
    }

    func finish(_ action: Action) {
        guard !finished else { return }
        finished = true
        close()
        DispatchQueue.main.async { [shot] in action.perform(with: shot) }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any] else { return }
        if let index = body["index"] as? Int, shot.choices.indices.contains(index) {
            finish(SendPanel.action(for: shot.choices[index]))
        } else if let name = body["action"] as? String, let action = ["copy": Action.copy, "desktop": .save][name] {
            finish(action)
        }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        wasKey = true
    }

    func windowDidResignKey(_ notification: Notification) {
        if wasKey { finish(.save) }
    }

    private func close() {
        guard let window else { return }
        window.delegate = nil
        (window.contentView as? WKWebView)?.configuration.userContentController.removeScriptMessageHandler(forName: SendPanel.handlerName)
        window.orderOut(nil)
        self.window = nil
        onClose()
    }

    private func makeWebView(size: NSSize) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.userContentController.add(WeakMessageHandler(self), name: SendPanel.handlerName)
        let webView = WKWebView(frame: NSRect(origin: .zero, size: size), configuration: configuration)
        webView.setValue(false, forKey: "drawsBackground")
        webView.loadHTMLString(SendPanel.html(for: shot), baseURL: nil)
        return webView
    }

    private static func html(for shot: Shot) -> String {
        guard let url = Bundle.main.url(forResource: "panel", withExtension: "html"),
              let template = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        let dark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let payload = Payload(dark: dark, choices: shot.choices, shot: shot.info())
        let json = (try? JSONEncoder().encode(payload)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return template.replacingOccurrences(of: "__DATA__", with: json)
    }

    private static func action(for choice: Choice) -> Action {
        switch choice.action {
        case .attach: return .attach(sessionID: choice.sid ?? "")
        case .new: return .newSession(dir: choice.dir ?? NSHomeDirectory())
        }
    }

    private static func frame(for choices: [Choice]) -> NSRect {
        let sections = choices.contains { $0.action == .attach } ? 2.0 : 1.0
        let panelHeight = min(660, max(470, chrome + Double(choices.count) * row + sections * section))
        let size = NSSize(width: width + 2 * margin, height: panelHeight + 2 * margin)
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens[0]
        let visible = screen.visibleFrame
        let origin = NSPoint(x: visible.midX - size.width / 2, y: visible.minY + (visible.height - size.height) * 2 / 3)
        return NSRect(origin: origin, size: size)
    }
}
