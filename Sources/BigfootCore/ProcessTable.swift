import Darwin
import Foundation

struct RunningProcess: Equatable {
    let parent: pid_t
    let path: String
    let bytes: UInt64
}

struct ProcessTable {
    let processes: [pid_t: RunningProcess]
    /// Returns the pid of the app macOS holds responsible for a process, or a value below 1 if unknown.
    let responsiblePid: (pid_t) -> pid_t

    func usageByApp() -> [AppUsage] {
        var bytesByApp: [String: UInt64] = [:]
        for (pid, process) in processes {
            let owner = processes[owningPid(of: pid)] ?? process
            bytesByApp[Self.appName(forPath: owner.path), default: 0] += process.bytes
        }
        return bytesByApp
            .map { AppUsage(name: $0.key, bytes: $0.value) }
            .sorted { ($1.bytes, $0.name) < ($0.bytes, $1.name) }
    }

    /// Follows a helper up to the app it belongs to.
    ///
    /// Browser tabs are started by the system rather than the browser, so the
    /// responsible app takes priority over the parent process.
    func owningPid(of start: pid_t) -> pid_t {
        var pid = start
        var visited: Set<pid_t> = []
        while visited.insert(pid).inserted, let process = processes[pid] {
            let responsible = responsiblePid(pid)
            let owner = responsible > 0 && responsible != pid ? responsible : process.parent
            guard owner > 1, processes[owner] != nil else { break }
            pid = owner
        }
        return pid
    }

    static func appName(forPath path: String) -> String {
        let components = path.split(separator: "/")
        if let bundle = components.dropLast().first(where: { $0.hasSuffix(".app") }) {
            return String(bundle.dropLast(".app".count))
        }
        return components.last.map(String.init) ?? path
    }
}
