import Foundation

public struct AppUsage: Identifiable, Equatable, Sendable {
    public let name: String
    public let bytes: UInt64

    public var id: String { name }

    public init(name: String, bytes: UInt64) {
        self.name = name
        self.bytes = bytes
    }
}

public struct MemorySnapshot: Equatable, Sendable {
    /// Largest first.
    public let apps: [AppUsage]
    public let totalBytes: UInt64
    public let checkedAt: Date

    public init(apps: [AppUsage], totalBytes: UInt64, checkedAt: Date) {
        self.apps = apps
        self.totalBytes = totalBytes
        self.checkedAt = checkedAt
    }

    /// Fraction of the Mac's memory, from 0 to 1.
    public func share(of app: AppUsage) -> Double {
        Double(app.bytes) / Double(totalBytes)
    }

    public func apps(overPercent limit: Double) -> [AppUsage] {
        apps.filter { share(of: $0) * 100 > limit }
    }
}
