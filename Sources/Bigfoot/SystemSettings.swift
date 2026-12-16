import AppKit

@MainActor
enum SystemSettings {
    static func openNotifications() {
        open("com.apple.Notifications-Settings.extension?id=\(Bundle.main.bundleIdentifier ?? "")")
    }

    static func openAutomation() {
        open("com.apple.settings.PrivacySecurity.extension?Privacy_Automation")
    }

    private static func open(_ pane: String) {
        if let url = URL(string: "x-apple.systempreferences:\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }
}
