import Foundation

public struct SnapshotStore: Sendable {
    public enum Kind: String, Sendable {
        case manual = "Snapshot"
        case automatic = "Automatic snapshot"
    }

    public static let automaticSnapshotsKept = 200

    private let folder: URL
    private let timeZone: TimeZone

    public init(
        folder: URL = .applicationSupportDirectory.appending(path: "Bigfoot/Snapshots"),
        timeZone: TimeZone = .current
    ) {
        self.folder = folder
        self.timeZone = timeZone
    }

    /// Returns the saved file. The oldest automatic snapshots are removed, manual ones never are.
    @discardableResult
    public func save(_ snapshot: MemorySnapshot, limitPercent: Double, kind: Kind) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let time = DateFormatter.fixed("yyyy-MM-dd HH.mm.ss", in: timeZone).string(from: snapshot.checkedAt)
        let file = folder.appending(path: "\(kind.rawValue) \(time).csv")
        let table = SnapshotTable(snapshot: snapshot, limitPercent: limitPercent, timeZone: timeZone)
        try Data(table.csv.utf8).write(to: file, options: .atomic)
        if kind == .automatic { try removeOldAutomaticSnapshots() }
        return file
    }

    private func removeOldAutomaticSnapshots() throws {
        let oldestFirst = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.lastPathComponent.hasPrefix(Kind.automatic.rawValue) }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
        for file in oldestFirst.dropLast(Self.automaticSnapshotsKept) {
            try FileManager.default.removeItem(at: file)
        }
    }
}
