/// Explains, once per launch, that ClaudeShot was refused permission to control iTerm2.
enum PermissionAlert {
    private static var shown = false

    static func showOnce() {
        guard !shown else { return }
        shown = true
        SettingsAlert.show("ClaudeShot can't control iTerm2",
                           "Turn on iTerm2 under ClaudeShot in System Settings > Privacy & Security > Automation.",
                           opening: "com.apple.preference.security?Privacy_Automation")
    }
}
