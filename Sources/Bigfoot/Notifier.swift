import AppKit
import BigfootCore
import UserNotifications

@MainActor
final class Notifier: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()

    override init() {
        super.init()
        center.delegate = self
    }

    func requestPermission() async {
        _ = try? await center.requestAuthorization(options: [.alert])
    }

    func isAllowed() async -> Bool {
        await center.notificationSettings().authorizationStatus == .authorized
    }

    func notify(about app: AppUsage, share: Double, limitPercent: Double) async {
        let content = UNMutableNotificationContent()
        content.title = "\(app.name) is using a lot of memory"
        content.body = "\(app.bytes.memorySize), \(share.wholePercent) of your memory. "
            + "Your limit is \((limitPercent / 100).wholePercent)."
        // Using the app's name as the identifier replaces its previous notification.
        try? await center.add(UNNotificationRequest(identifier: app.name, content: content, trigger: nil))
    }

    static func openSettings() {
        let bundleID = Bundle.main.bundleIdentifier ?? ""
        let address = "x-apple.systempreferences:com.apple.Notifications-Settings.extension?id=\(bundleID)"
        if let url = URL(string: address) {
            NSWorkspace.shared.open(url)
        }
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }
}
