import Foundation
import Testing
@testable import BigfootCore

private let megabyte: UInt64 = 1 << 20

private func output(of tool: String, _ arguments: String...) throws -> String {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(filePath: tool)
    process.arguments = arguments
    process.environment = ["LC_ALL": "C"]
    process.standardOutput = pipe
    try process.run()
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

private func readProcesses() throws -> [ProcessUsage] {
    try MemoryReader.snapshot().apps.flatMap(\.processes)
}

@Test func readsThisMac() throws {
    let snapshot = try MemoryReader.snapshot()
    #expect(!snapshot.apps.isEmpty)
    #expect(snapshot.apps == snapshot.apps.sorted { $0.bytes > $1.bytes })
    let thisProcess = try #require(snapshot.apps.flatMap(\.processes).first { $0.pid == getpid() })
    let startedAt = try #require(thisProcess.startedAt)
    #expect(startedAt < .now && startedAt > .now - 3600)
}

@Test func measuresTheFootprintOfAProcess() throws {
    let measured = try #require(try readProcesses().first { $0.pid == getpid() }).bytes
    let top = try output(of: "/usr/bin/top", "-l", "1", "-pid", "\(getpid())", "-stats", "pid,ppid,mem")
    let expected = try #require(TopOutput.parse(top).first).bytes
    #expect(measured.distance(to: expected).magnitude < 10 * megabyte)
}

/// `top` rounds sizes over 10 MB to whole megabytes.
@Test func prefersExactSizesToRoundedOnes() throws {
    let large = try readProcesses().filter { $0.bytes > 10 * megabyte }
    #expect(large.contains { !$0.bytes.isMultiple(of: megabyte) })
}

@Test func readsWhichScriptAProcessRunsAndWhere() throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try Data("sleep 60".utf8).write(to: folder.appending(path: "nap.pl"))
    let perl = Process()
    perl.executableURL = URL(filePath: "/usr/bin/perl")
    perl.arguments = ["nap.pl"]
    perl.currentDirectoryURL = folder
    try perl.run()
    defer {
        perl.terminate()
        try? FileManager.default.removeItem(at: folder)
    }
    let usage = try #require(try readProcesses().first { $0.pid == perl.processIdentifier })
    #expect(usage.part.hasSuffix(" nap.pl"))
    let workingFolder = try #require(LaunchDetails.read(of: perl.processIdentifier).folder)
    #expect(workingFolder.hasSuffix("/\(folder.lastPathComponent)"))
}

@Test func readsMemoryStateOfThisMac() throws {
    let system = SystemMemory.current()
    let swap = try output(of: "/usr/sbin/sysctl", "-n", "vm.swapusage")
    let swapUsed = try #require(swap.firstMatch(of: /used = ([\d.]+)M/).flatMap { Double($0.1) })
    #expect(try output(of: "/usr/sbin/sysctl", "-n", "hw.memsize") == "\(system.totalBytes)")
    #expect(abs(Double(system.swapUsedBytes) / Double(megabyte) - swapUsed) < 64)
    #expect(
        try output(of: "/usr/sbin/sysctl", "-n", "kern.memorystatus_vm_pressure_level") == "\(system.pressure.rawValue)"
    )
}

@Test func understandsEveryMemoryPressureLevel() {
    func pressure(_ level: DispatchSource.MemoryPressureEvent) -> MemoryPressure? {
        MemoryPressure(rawValue: Int32(level.rawValue))
    }
    #expect(pressure(.normal) == .normal)
    #expect(pressure(.warning) == .warning)
    #expect(pressure(.critical) == .critical)
}
