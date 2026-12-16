import Darwin
import Foundation

public struct ProcessUsage: Equatable, Sendable {
    public let pid: pid_t
    public let parent: pid_t
    /// Together with the pid, identifies a process across snapshots, since macOS reuses pids.
    public let startedAt: Date?
    public let path: String
    /// What the process does for its app, such as "Web pages".
    public let part: String
    /// The site a web page process is showing, if known.
    public let site: String?
    public let bytes: UInt64

    public init(
        pid: pid_t,
        parent: pid_t,
        startedAt: Date?,
        path: String,
        part: String,
        site: String? = nil,
        bytes: UInt64
    ) {
        self.pid = pid
        self.parent = parent
        self.startedAt = startedAt
        self.path = path
        self.part = part
        self.site = site
        self.bytes = bytes
    }
}

/// All processes that do the same job for an app, or show the same site.
public struct AppPart: Identifiable, Equatable, Sendable {
    public let name: String
    public let processCount: Int
    public let bytes: UInt64
    public let largestBytes: UInt64

    public var id: String { name }
}

public struct AppUsage: Identifiable, Equatable, Sendable {
    public let name: String
    public let bytes: UInt64
    /// Largest first.
    public let processes: [ProcessUsage]

    public var id: String { name }

    public init(name: String, bytes: UInt64, processes: [ProcessUsage] = []) {
        self.name = name
        self.bytes = bytes
        self.processes = processes
    }

    /// Largest first.
    public var parts: [AppPart] {
        Dictionary(grouping: processes) { $0.site ?? $0.part }
            .map { name, processes in
                let sizes = processes.map(\.bytes)
                return AppPart(
                    name: name,
                    processCount: sizes.count,
                    bytes: sizes.reduce(0, +),
                    largestBytes: sizes.max() ?? 0
                )
            }
            .sorted { ($1.bytes, $0.name) < ($0.bytes, $1.name) }
    }
}
