import Foundation
import Testing
@testable import BigfootCore

private let megabyte: UInt64 = 1 << 20
private let jerusalem = TimeZone(identifier: "Asia/Jerusalem")!
private let evening = Date(timeIntervalSince1970: 1_797_444_322)

private func snapshot(
    path: String = "/Applications/Chat.app/Contents/MacOS/Chat",
    app: String = "Chat",
    site: String? = nil,
    pressure: MemoryPressure = .normal,
    checkedAt: Date = evening
) -> MemorySnapshot {
    let process = ProcessUsage(
        pid: 42, parent: 1, startedAt: evening - 3600, path: path, part: "App itself", site: site,
        bytes: 300 * megabyte
    )
    return MemorySnapshot(
        apps: [AppUsage(name: app, bytes: 300 * megabyte, processes: [process])],
        system: SystemMemory(totalBytes: 1000 * megabyte, swapUsedBytes: 50 * megabyte, pressure: pressure),
        checkedAt: checkedAt
    )
}

private func rows(_ snapshot: MemorySnapshot, home: String = "/Users/me") -> [String] {
    SnapshotTable(snapshot: snapshot, limitPercent: 25, timeZone: jerusalem, homeFolder: home)
        .csv.split(separator: "\n").map(String.init)
}

@Test func writesEverythingNeededToTraceAProcess() {
    #expect(rows(snapshot(pressure: .critical)) == [
        "Checked at,App,App memory (MB),App share (%),Process,Part,Site,Memory (MB),PID,Parent PID,Started,Location,"
            + "Mac memory (MB),Swap used (MB),Memory pressure,Limit (%)",
        "2026-12-16 20:05:22 +0200,Chat,300.0,30.0,Chat,App itself,,300.0,42,1,2026-12-16 19:05:22 +0200,"
            + "/Applications/Chat.app/Contents/MacOS/Chat,1000.0,50.0,Critical,25",
    ])
}

@Test func recordsTheSiteOfAWebPage() {
    #expect(rows(snapshot(site: "video.example"))[1].contains(",App itself,video.example,300.0,"))
}

@Test func quotesNamesThatWouldBreakTheTable() {
    #expect(rows(snapshot(app: #"A, "B""#))[1].contains(#","A, ""B""","#))
}

@Test func hidesTheHomeFolderName() {
    let row = rows(snapshot(path: "/Users/me/tools/run"))[1]
    #expect(row.contains(",~/tools/run,"))
    #expect(!row.contains("/Users/me"))
}

@Test func keepsAnAutomaticRecordOnlyWhenSomethingIsWrong() {
    #expect(!snapshot().needsRecord(limitPercent: 40, after: nil))
    #expect(snapshot().needsRecord(limitPercent: 25, after: nil))
    #expect(snapshot(pressure: .warning).needsRecord(limitPercent: 40, after: nil))
}

@Test func skipsARepeatedRecordWithinAMinute() {
    let first = snapshot(pressure: .warning)
    #expect(!snapshot(pressure: .warning, checkedAt: evening + 30).needsRecord(limitPercent: 25, after: first))
    #expect(snapshot(pressure: .warning, checkedAt: evening + 60).needsRecord(limitPercent: 25, after: first))
}

@Test func recordsAtOnceWhenMemoryGetsWorse() {
    let first = snapshot(pressure: .warning)
    #expect(snapshot(pressure: .critical, checkedAt: evening + 1).needsRecord(limitPercent: 25, after: first))
}

private func withStore(_ body: (SnapshotStore, URL) throws -> Void) throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    try body(SnapshotStore(folder: folder, timeZone: jerusalem), folder)
}

@Test func savesASnapshotNamedByItsTime() throws {
    try withStore { store, folder in
        let file = try store.save(snapshot(), limitPercent: 25, kind: .manual)
        #expect(file.lastPathComponent == "Snapshot 2026-12-16 20.05.22.csv")
        #expect(try String(contentsOf: file, encoding: .utf8).contains("Chat"))
    }
}

@Test func removesOnlyTheOldestAutomaticSnapshots() throws {
    try withStore { store, folder in
        let kept = SnapshotStore.automaticSnapshotsKept
        try store.save(snapshot(), limitPercent: 25, kind: .manual)
        for minute in 0..<kept {
            let name = "Automatic snapshot 2026-01-01 \(10 + minute / 60).\(10 + minute % 60).00.csv"
            try Data().write(to: folder.appending(path: name))
        }
        try store.save(snapshot(), limitPercent: 25, kind: .automatic)
        let names = try FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false)).sorted()
        #expect(names.count == kept + 1)
        #expect(!names.contains("Automatic snapshot 2026-01-01 10.10.00.csv"))
        #expect(names.contains("Automatic snapshot 2026-12-16 20.05.22.csv"))
        #expect(names.contains("Snapshot 2026-12-16 20.05.22.csv"))
    }
}

@Test func readsMemoryStateOfThisMac() {
    let system = SystemMemory.current()
    #expect(system.totalBytes == ProcessInfo.processInfo.physicalMemory)
}
