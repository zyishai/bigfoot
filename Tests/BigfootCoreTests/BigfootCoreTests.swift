import Foundation
import Testing
@testable import BigfootCore

private let safariPath = "/System/Applications/Safari.app/Contents/MacOS/Safari"
private let tabPath = "/System/Library/Frameworks/WebKit.framework/XPCServices/WebContent.xpc/Contents/MacOS/WebContent"

private func table(
    _ processes: [pid_t: RunningProcess],
    responsible: [pid_t: pid_t] = [:]
) -> ProcessTable {
    ProcessTable(processes: processes) { responsible[$0] ?? -1 }
}

private func sizes(_ apps: [AppUsage]) -> [String: UInt64] {
    Dictionary(uniqueKeysWithValues: apps.map { ($0.name, $0.bytes) })
}

@Test func parsesTopRowsAndSkipsHeader() {
    let output = """
    Processes: 665 total, 3 running
    2026/12/16 16:16:33
    PhysMem: 31G used (3427M wired, 1044M compressor), 159M unused.

    PID    PPID  MEM
    38517  1     1172M
    425*   1     12G
    27458  27452 5728K
    99     1     0B
    """
    #expect(TopOutput.parse(output) == [
        .init(pid: 38517, parent: 1, bytes: 1172 << 20),
        .init(pid: 425, parent: 1, bytes: 12 << 30),
        .init(pid: 27458, parent: 27452, bytes: 5728 << 10),
        .init(pid: 99, parent: 1, bytes: 0),
    ])
}

@Test func countsBrowserTabsTowardTheBrowser() {
    let usage = table(
        [
            10: RunningProcess(parent: 1, path: safariPath, bytes: 100),
            11: RunningProcess(parent: 1, path: tabPath, bytes: 300),
            12: RunningProcess(parent: 1, path: tabPath, bytes: 50),
        ],
        responsible: [10: 10, 11: 10, 12: 10]
    ).usageByApp()
    #expect(sizes(usage) == ["Safari": 450])
}

@Test func countsDescendantsThatDisownTheirApp() {
    let usage = table(
        [
            20: RunningProcess(parent: 1, path: "/Applications/Editor.app/Contents/MacOS/Editor", bytes: 1),
            21: RunningProcess(parent: 20, path: "/opt/tools/runner", bytes: 2),
            22: RunningProcess(parent: 21, path: "/usr/bin/python3", bytes: 4),
        ],
        responsible: [20: 20, 21: 21, 22: 21]
    ).usageByApp()
    #expect(sizes(usage) == ["Editor": 7])
}

@Test func countsHelpersTowardTheResponsibleAppOverTheirParent() {
    let usage = table(
        [
            20: RunningProcess(parent: 1, path: "/Applications/Editor.app/Contents/MacOS/Editor", bytes: 1),
            30: RunningProcess(parent: 1, path: "/Applications/Terminal.app/Contents/MacOS/Terminal", bytes: 2),
            31: RunningProcess(parent: 30, path: "/opt/tools/runner", bytes: 4),
        ],
        responsible: [31: 20]
    ).usageByApp()
    #expect(sizes(usage) == ["Editor": 5, "Terminal": 2])
}

@Test func keepsAppsApartFromTheSystemProcessThatStartsThem() {
    let usage = table([
        1: RunningProcess(parent: 0, path: "/sbin/launchd", bytes: 1),
        10: RunningProcess(parent: 1, path: safariPath, bytes: 100),
    ]).usageByApp()
    #expect(sizes(usage) == ["Safari": 100, "launchd": 1])
}

@Test func separatesTheAppFromItsHelpers() {
    let usage = table(
        [
            10: RunningProcess(parent: 1, path: safariPath, bytes: 100),
            11: RunningProcess(parent: 1, path: "/WebKit.framework/com.apple.WebKit.WebContent", bytes: 300),
        ],
        responsible: [10: 10, 11: 10]
    ).usageByApp()
    #expect(usage[0].processes.map(\.part) == ["Web pages", "App itself"])
}

@Test func keepsProcessWhoseAppHasQuit() {
    let usage = table(
        [30: RunningProcess(parent: 1, path: "/usr/libexec/helper", bytes: 5)],
        responsible: [30: 999]
    ).usageByApp()
    #expect(sizes(usage) == ["helper": 5])
}

@Test(.timeLimit(.minutes(1))) func stopsWhenOwnershipLoops() {
    let processes = table(
        [
            40: RunningProcess(parent: 41, path: "/a", bytes: 1),
            41: RunningProcess(parent: 40, path: "/b", bytes: 1),
        ]
    )
    #expect([40, 41].contains(processes.owningPid(of: 40)))
}

@Test(arguments: [
    (safariPath, "Safari"),
    ("/Applications/Chat.app/Contents/Frameworks/Chat Helper.app/Contents/MacOS/Chat Helper", "Chat"),
    ("/usr/sbin/cupsd", "cupsd"),
])
func namesAppByOutermostBundle(path: String, expected: String) {
    #expect(ProcessTable.appName(forPath: path) == expected)
}

@Test func findsOnlyAppsAboveTheLimit() {
    let over = AppUsage(name: "Over", bytes: 26)
    let atLimit = AppUsage(name: "At limit", bytes: 25)
    let system = SystemMemory(totalBytes: 100, swapUsedBytes: 0, pressure: .normal)
    let snapshot = MemorySnapshot(apps: [over, atLimit], system: system, checkedAt: .now)
    #expect(snapshot.apps(overPercent: 25) == [over])
}
