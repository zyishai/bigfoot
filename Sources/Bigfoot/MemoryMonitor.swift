import Foundation
import BigfootCore
import Observation

@MainActor
@Observable
final class MemoryMonitor {
    enum Status {
        case normal, overLimit, failed

        var symbolName: String {
            switch self {
            case .normal: "memorychip"
            case .overLimit: "exclamationmark.triangle.fill"
            case .failed: "questionmark.circle"
            }
        }

        var accessibilityLabel: String {
            switch self {
            case .normal: "Bigfoot"
            case .overLimit: "Bigfoot, an app is over your limit"
            case .failed: "Bigfoot, couldn't check memory"
            }
        }
    }

    static let limitRange = 5.0...90.0
    private static let defaultLimit = 25.0
    private static let limitKey = "limitPercent"
    private static let checkInterval = Duration.seconds(600)

    private(set) var snapshot: MemorySnapshot?
    private(set) var lastCheckFailed = false
    private(set) var canNotify = true
    var limitPercent: Double {
        didSet { UserDefaults.standard.set(limitPercent, forKey: Self.limitKey) }
    }

    private let notifier: Notifier
    private var alertGate = AlertGate()
    private var checks: Task<Void, Never>?
    private var napPrevention: (any NSObjectProtocol)?

    init(notifier: Notifier) {
        self.notifier = notifier
        UserDefaults.standard.register(defaults: [Self.limitKey: Self.defaultLimit])
        limitPercent = UserDefaults.standard.double(forKey: Self.limitKey)
    }

    var status: Status {
        if lastCheckFailed { return .failed }
        return appsOverLimit.isEmpty ? .normal : .overLimit
    }

    private var appsOverLimit: [AppUsage] {
        snapshot?.apps(overPercent: limitPercent) ?? []
    }

    func start() {
        // Keeps macOS from delaying checks while the app sits in the background. The Mac can still sleep.
        napPrevention = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep,
            reason: "Checking memory every 10 minutes"
        )
        Task { await notifier.requestPermission() }
        checks = Task {
            while !Task.isCancelled {
                await refresh()
                await notifyAboutAppsOverLimit()
                try? await Task.sleep(for: Self.checkInterval)
            }
        }
    }

    func refresh() async {
        canNotify = await notifier.isAllowed()
        do {
            snapshot = try await Task.detached { try MemoryReader.snapshot() }.value
            lastCheckFailed = false
        } catch {
            lastCheckFailed = true
        }
    }

    private func notifyAboutAppsOverLimit() async {
        guard canNotify, !lastCheckFailed, let snapshot else { return }
        for app in alertGate.appsToAlert(among: appsOverLimit) {
            await notifier.notify(about: app, share: snapshot.share(of: app), limitPercent: limitPercent)
        }
    }
}
