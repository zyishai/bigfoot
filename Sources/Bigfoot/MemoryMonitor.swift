import Foundation
import BigfootCore
import Observation

@MainActor
@Observable
final class MemoryMonitor {
    enum Status {
        case normal, overLimit, failed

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
    private static let showsSitesKey = "showsSiteNames"
    private static let checkInterval = Duration.seconds(600)

    private(set) var snapshot: MemorySnapshot?
    private(set) var lastCheckFailed = false
    private(set) var canNotify = true
    private(set) var siteAccess = SafariTabs.Access.notRunning
    var limitPercent: Double {
        didSet { UserDefaults.standard.set(limitPercent, forKey: Self.limitKey) }
    }
    var showsSites = UserDefaults.standard.bool(forKey: showsSitesKey) {
        didSet { UserDefaults.standard.set(showsSites, forKey: Self.showsSitesKey) }
    }

    private let notifier: Notifier
    private let snapshotStore = SnapshotStore()
    private var lastRecord: MemorySnapshot?
    private var alertGate = AlertGate()
    private var checks: Task<Void, Never>?
    private var lowMemoryWarnings: (any DispatchSourceMemoryPressure)?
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
                await check()
                try? await Task.sleep(for: Self.checkInterval)
            }
        }
        checkWhenMemoryRunsLow()
    }

    private func checkWhenMemoryRunsLow() {
        let warnings = DispatchSource.makeMemoryPressureSource(eventMask: [.warning, .critical], queue: .main)
        warnings.setEventHandler { [weak self] in
            Task { @MainActor in await self?.check() }
        }
        warnings.activate()
        lowMemoryWarnings = warnings
    }

    private func check() async {
        await refresh()
        await notifyAboutAppsOverLimit()
        await recordIfNeeded()
    }

    func refresh() async {
        canNotify = await notifier.isAllowed()
        let showsSites = showsSites
        if showsSites { siteAccess = await Task.detached { SafariTabs.access() }.value }
        do {
            snapshot = try await Task.detached { try MemoryReader.snapshot(includingSites: showsSites) }.value
            lastCheckFailed = false
        } catch {
            lastCheckFailed = true
        }
    }

    func askForSiteAccess() async {
        siteAccess = await Task.detached { SafariTabs.access(askIfNeeded: true) }.value
        await refresh()
    }

    private func notifyAboutAppsOverLimit() async {
        guard canNotify, !lastCheckFailed, let snapshot else { return }
        for app in alertGate.appsToAlert(among: appsOverLimit) {
            await notifier.notify(about: app, share: snapshot.share(of: app), limitPercent: limitPercent)
        }
    }

    /// Returns the saved file, or nil if it couldn't be saved.
    func saveSnapshot() async -> URL? {
        await refresh()
        return lastCheckFailed ? nil : await save(.manual)
    }

    private func recordIfNeeded() async {
        guard !lastCheckFailed,
              let snapshot, snapshot.needsRecord(limitPercent: limitPercent, after: lastRecord)
        else { return }
        lastRecord = snapshot
        _ = await save(.automatic)
    }

    private func save(_ kind: SnapshotStore.Kind) async -> URL? {
        guard let snapshot else { return nil }
        let store = snapshotStore
        let limit = limitPercent
        do {
            return try await Task.detached { try store.save(snapshot, limitPercent: limit, kind: kind) }.value
        } catch {
            NSLog("Could not save a snapshot: \(error.localizedDescription)")
            return nil
        }
    }
}
