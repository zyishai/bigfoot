import Darwin
import Foundation

enum ProcessArguments {
    /// macOS only allows this for the user's own processes. Returns an empty list for others.
    static func read(of pid: pid_t) -> [String] {
        var query = [CTL_KERN, KERN_PROCARGS2, pid]
        var size = 0
        guard sysctl(&query, UInt32(query.count), nil, &size, nil, 0) == 0 else { return [] }
        var buffer = [UInt8](repeating: 0, count: size)
        guard sysctl(&query, UInt32(query.count), &buffer, &size, nil, 0) == 0 else { return [] }
        return parse(Array(buffer.prefix(size)))
    }

    /// The layout is the argument count, the program's path, padding, the arguments, then the environment.
    static func parse(_ buffer: [UInt8]) -> [String] {
        let countSize = MemoryLayout<Int32>.size
        guard buffer.count > countSize else { return [] }
        let count = buffer.withUnsafeBytes { $0.loadUnaligned(as: Int32.self) }
        return buffer.dropFirst(countSize)
            .drop { $0 != 0 }
            .drop { $0 == 0 }
            .split(separator: 0, maxSplits: max(Int(count), 0), omittingEmptySubsequences: false)
            .prefix(max(Int(count), 0))
            .map { String(decoding: $0, as: UTF8.self) }
    }
}
