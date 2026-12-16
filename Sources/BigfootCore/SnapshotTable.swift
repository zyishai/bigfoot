import Foundation

/// A snapshot as a spreadsheet with one row per process. Every row stands on its own, so files can be combined.
struct SnapshotTable {
    let snapshot: MemorySnapshot
    let limitPercent: Double
    let timeZone: TimeZone
    var homeFolder = NSHomeDirectory()

    private static let headings = [
        "Checked at", "App", "App memory (MB)", "App share (%)", "Process", "Part", "Site", "Memory (MB)", "PID",
        "Parent PID", "Started", "Location", "Mac memory (MB)", "Swap used (MB)", "Memory pressure", "Limit (%)",
    ]

    var csv: String {
        let timestamps = DateFormatter.fixed("yyyy-MM-dd HH:mm:ss Z", in: timeZone)
        let checkedAt = timestamps.string(from: snapshot.checkedAt)
        let system = [
            Self.megabytes(snapshot.system.totalBytes),
            Self.megabytes(snapshot.system.swapUsedBytes),
            "\(snapshot.system.pressure)".capitalized,
            Self.decimal(limitPercent, places: 0),
        ]
        let rows = snapshot.apps.flatMap { app in
            let appColumns = [
                checkedAt, app.name, Self.megabytes(app.bytes), Self.decimal(snapshot.share(of: app) * 100, places: 1),
            ]
            return app.processes.map { process in
                appColumns + [
                    URL(filePath: process.path).lastPathComponent,
                    process.part,
                    process.site ?? "",
                    Self.megabytes(process.bytes),
                    "\(process.pid)",
                    "\(process.parent)",
                    process.startedAt.map(timestamps.string) ?? "",
                    withoutHomeFolder(process.path),
                ] + system
            }
        }
        return ([Self.headings] + rows)
            .map { $0.map(Self.quoted).joined(separator: ",") + "\n" }
            .joined()
    }

    private func withoutHomeFolder(_ path: String) -> String {
        path.hasPrefix(homeFolder + "/") ? "~" + path.dropFirst(homeFolder.count) : path
    }

    private static func megabytes(_ bytes: UInt64) -> String {
        decimal(Double(bytes) / Double(1 << 20), places: 1)
    }

    private static func decimal(_ value: Double, places: Int) -> String {
        String(format: "%.\(places)f", value)
    }

    private static func quoted(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0.isNewline }) else { return field }
        return "\"" + field.replacing("\"", with: "\"\"") + "\""
    }
}

extension DateFormatter {
    static func fixed(_ format: String, in timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = format
        return formatter
    }
}
