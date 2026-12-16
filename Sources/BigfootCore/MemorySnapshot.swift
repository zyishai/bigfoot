import Foundation

public struct MemorySnapshot: Equatable, Sendable {
    /// Largest first.
    public let apps: [AppUsage]
    public let system: SystemMemory
    public let checkedAt: Date

    public init(apps: [AppUsage], system: SystemMemory, checkedAt: Date) {
        self.apps = apps
        self.system = system
        self.checkedAt = checkedAt
    }

    /// Fraction of the Mac's memory, from 0 to 1.
    public func share(of app: AppUsage) -> Double {
        Double(app.bytes) / Double(system.totalBytes)
    }

    public func apps(overPercent limit: Double) -> [AppUsage] {
        apps.filter { share(of: $0) * 100 > limit }
    }

    /// Whether an app is over the limit or the Mac itself is running low on memory.
    ///
    /// Repeats within a minute of the previous record are skipped, unless the memory pressure has changed.
    public func needsRecord(limitPercent: Double, after previous: MemorySnapshot?) -> Bool {
        guard system.pressure != .normal || !apps(overPercent: limitPercent).isEmpty else { return false }
        guard let previous else { return true }
        return system.pressure != previous.system.pressure || checkedAt.timeIntervalSince(previous.checkedAt) >= 60
    }
}
