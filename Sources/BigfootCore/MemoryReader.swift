import Darwin
import Foundation

public enum MemoryReaderError: Error {
    case appLookupUnavailable
    case topFailed
}

public enum MemoryReader {
    private typealias ResponsiblePidFunction = @convention(c) (pid_t) -> pid_t

    /// Measures every running app. Sizes include compressed memory.
    ///
    /// Safari's site names are included only if the person has allowed Bigfoot to read them.
    public static func snapshot(includingSites: Bool = false) throws -> MemorySnapshot {
        let table = ProcessTable(
            processes: try readProcesses(),
            responsiblePid: try responsiblePidLookup(),
            launchDetails: LaunchDetails.read,
            sites: includingSites ? SafariTabs.sitesByProcess() : [:]
        )
        return MemorySnapshot(apps: table.usageByApp(), system: .current(), checkedAt: .now)
    }

    /// `top` can read system processes but rounds large sizes, so exact figures are used where macOS allows it.
    private static func readProcesses() throws -> [pid_t: RunningProcess] {
        let startTimes = startTimes()
        var processes: [pid_t: RunningProcess] = [:]
        for row in TopOutput.parse(try runTop()) {
            guard let path = executablePath(of: row.pid) else { continue }
            processes[row.pid] = RunningProcess(
                parent: row.parent,
                path: path,
                bytes: exactFootprint(of: row.pid) ?? row.bytes,
                startedAt: startTimes[row.pid]
            )
        }
        return processes
    }

    private static func runTop() throws -> String {
        let top = Process()
        let output = Pipe()
        top.executableURL = URL(filePath: "/usr/bin/top")
        top.arguments = TopOutput.arguments
        top.standardOutput = output
        try top.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        top.waitUntilExit()
        guard top.terminationStatus == 0 else { throw MemoryReaderError.topFailed }
        return String(decoding: data, as: UTF8.self)
    }

    private static func startTimes() -> [pid_t: Date] {
        var query = [CTL_KERN, KERN_PROC, KERN_PROC_ALL]
        let entrySize = MemoryLayout<kinfo_proc>.stride
        var size = 0
        guard sysctl(&query, UInt32(query.count), nil, &size, nil, 0) == 0 else { return [:] }
        var entries = [kinfo_proc](repeating: kinfo_proc(), count: size / entrySize)
        guard sysctl(&query, UInt32(query.count), &entries, &size, nil, 0) == 0 else { return [:] }
        return entries.prefix(size / entrySize).reduce(into: [:]) { times, entry in
            let start = entry.kp_proc.p_un.__p_starttime
            times[entry.kp_proc.p_pid] = Date(timeIntervalSince1970: Double(start.tv_sec) + Double(start.tv_usec) / 1e6)
        }
    }

    private static func executablePath(of pid: pid_t) -> String? {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        guard length > 0 else { return nil }
        return String(decoding: buffer.prefix(Int(length)), as: UTF8.self)
    }

    private static func exactFootprint(of pid: pid_t) -> UInt64? {
        var info = rusage_info_v4()
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
                proc_pid_rusage(pid, RUSAGE_INFO_V4, $0)
            }
        }
        return status == 0 ? info.ri_phys_footprint : nil
    }

    /// This function is not part of the public macOS SDK, so it has to be looked up at run time.
    private static func responsiblePidLookup() throws -> (pid_t) -> pid_t {
        let anyLoadedLibrary = UnsafeMutableRawPointer(bitPattern: -2)
        guard let symbol = dlsym(anyLoadedLibrary, "responsibility_get_pid_responsible_for_pid") else {
            throw MemoryReaderError.appLookupUnavailable
        }
        return unsafeBitCast(symbol, to: ResponsiblePidFunction.self)
    }
}
