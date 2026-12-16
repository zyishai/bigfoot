import Darwin
import Foundation

public enum MemoryPressure: Int32, Sendable {
    case normal = 1
    case warning = 2
    case critical = 4
}

public struct SystemMemory: Equatable, Sendable {
    public let totalBytes: UInt64
    public let swapUsedBytes: UInt64
    public let pressure: MemoryPressure

    public init(totalBytes: UInt64, swapUsedBytes: UInt64, pressure: MemoryPressure) {
        self.totalBytes = totalBytes
        self.swapUsedBytes = swapUsedBytes
        self.pressure = pressure
    }

    static func current() -> SystemMemory {
        let level = read("kern.memorystatus_vm_pressure_level", into: Int32(0))
        return SystemMemory(
            totalBytes: ProcessInfo.processInfo.physicalMemory,
            swapUsedBytes: read("vm.swapusage", into: xsw_usage()).xsu_used,
            pressure: MemoryPressure(rawValue: level) ?? .normal
        )
    }

    private static func read<Value: BitwiseCopyable>(_ name: String, into initial: Value) -> Value {
        var value = initial
        var size = MemoryLayout<Value>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : initial
    }
}
