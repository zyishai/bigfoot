import Darwin

enum TopOutput {
    static let arguments = ["-l", "1", "-stats", "pid,ppid,mem"]

    struct Row: Equatable {
        let pid: pid_t
        let parent: pid_t
        let bytes: UInt64
    }

    static func parse(_ output: String) -> [Row] {
        let pattern = /^(\d+)\S*\s+(\d+)\s+(\d+)([BKMG])/.anchorsMatchLineEndings()
        return output.matches(of: pattern).compactMap { match in
            guard let pid = pid_t(match.1), let parent = pid_t(match.2), let size = UInt64(match.3) else {
                return nil
            }
            return Row(pid: pid, parent: parent, bytes: size * multiplier(for: match.4))
        }
    }

    private static func multiplier(for unit: Substring) -> UInt64 {
        switch unit {
        case "K": 1 << 10
        case "M": 1 << 20
        case "G": 1 << 30
        default: 1
        }
    }
}
