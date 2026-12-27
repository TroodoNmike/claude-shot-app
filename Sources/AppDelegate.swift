import AppKit
import Carbon
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private static let keyCode = kVK_ANSI_4, modifiers = cmdKey | shiftKey

    private var statusItem: NSStatusItem?
    private var captureItem: NSMenuItem?
    private var loginItem: NSMenuItem?
    private var hotKey: HotKey?
    private var capture: Process?
    private var panel: SendPanel?

    /// Folders always offered for a new session: `defaults write com.michalklik.claudeshot extraDirs -array "~/code/app"`.
    private var extraDirs: [String] {
        UserDefaults.standard.stringArray(forKey: "extraDirs") ?? []
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = makeStatusItem()
        hotKey = HotKey(keyCode: Self.keyCode, modifiers: Self.modifiers) { [weak self] in self?.startCapture() }
        if hotKey == nil {
            captureItem?.title = "Capture Screenshot (⌘⇧4 is taken by another app)"
            NSLog("ClaudeShot: could not register Cmd+Shift+4")
        }
        openPanelFromArguments()
        // The alert would take focus from a panel opened by --panel, which closes it.
        if panel == nil { SystemShortcut.warnIfEnabled(keyCode: Self.keyCode, modifiers: Self.modifiers) }
    }

    @objc func startCapture() {
        panel?.finish(.save)
        guard capture == nil else { return }
        let shot = Shot()
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        process.arguments = ["-i", shot.url.path]
        process.terminationHandler = { [weak self] _ in
            DispatchQueue.main.async { self?.captureEnded(shot) }
        }
        do { try process.run() } catch { return NSLog("ClaudeShot: screencapture failed: %@", "\(error)") }
        capture = process
        shot.choices = Choices.build(extraDirs: extraDirs)
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem?.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func captureEnded(_ shot: Shot) {
        capture = nil
        if shot.exists { show(shot) }
    }

    private func show(_ shot: Shot) {
        let panel = SendPanel(shot: shot) { [weak self] in self?.panel = nil }
        self.panel = panel
        panel.show()
    }

    /// `open ClaudeShot.app --args --panel image.png` shows the panel for an existing image.
    private func openPanelFromArguments() {
        let arguments = ProcessInfo.processInfo.arguments
        guard let flag = arguments.firstIndex(of: "--panel"), flag + 1 < arguments.count else { return }
        let shot = Shot()
        try? FileManager.default.copyItem(at: URL(fileURLWithPath: arguments[flag + 1]), to: shot.url)
        shot.choices = Choices.build(extraDirs: extraDirs)
        if shot.exists { show(shot) }
    }

    @objc private func toggleOpenAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
        } catch {
            NSLog("ClaudeShot: open at login failed: %@", "\(error)")
        }
    }

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "camera.viewfinder", accessibilityDescription: "ClaudeShot")
        let menu = NSMenu()
        menu.delegate = self
        captureItem = menu.addItem(withTitle: "Capture Screenshot", action: #selector(startCapture), keyEquivalent: "4")
        captureItem?.keyEquivalentModifierMask = [.command, .shift]
        captureItem?.target = self
        menu.addItem(.separator())
        loginItem = menu.addItem(withTitle: "Open at Login", action: #selector(toggleOpenAtLogin), keyEquivalent: "")
        loginItem?.target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit ClaudeShot", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        return item
    }
}
