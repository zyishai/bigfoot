import Foundation
import Testing
@testable import BigfootCore

@Test(arguments: [
    ("https://www.youtube.com/watch?v=abc", "youtube.com"),
    ("https://docs.example.com/private/plan#salary", "docs.example.com"),
    ("https://me:hunter2@example.com/?token=hunter2", "example.com"),
    ("http://localhost:3000/admin", "localhost:3000"),
])
func keepsOnlyTheSiteOfAnAddress(address: String, expected: String) {
    #expect(SafariTabs.siteName(ofAddress: address) == expected)
}

@Test(arguments: [
    "", "about:blank", "favorites://", "file:///Users/me/taxes.html", "safari-web-extension://1A2B/page.html",
])
func ignoresAddressesThatAreNotSites(address: String) {
    #expect(SafariTabs.siteName(ofAddress: address) == nil)
}

@Test func matchesSitesToTheProcessesShowingThem() {
    let sites = SafariTabs.sites(
        pids: [10, 11, 12, 12, 12, 0],
        addresses: [
            "https://news.example/1", "about:blank",
            "https://mail.example.com/a", "https://docs.example.com/b", "https://mail.example.com/c",
            "https://asleep.example",
        ]
    )
    #expect(sites == [10: "news.example", 12: "docs.example.com, mail.example.com"])
}

@Test func matchesNothingWhenATabOpensOrClosesMidway() {
    #expect(SafariTabs.sites(pids: [10], addresses: ["https://a.example", "https://b.example"]).isEmpty)
}

@Test func readsTabsFromEveryWindow() {
    func list(_ items: [NSAppleEventDescriptor]) -> NSAppleEventDescriptor {
        items.reduce(into: .list()) { $0.insert($1, at: 0) }
    }
    let windows = list([
        list([.init(int32: 10), .init(int32: 11)]),
        list([]),
        list([.init(int32: 12)]),
    ])
    #expect(SafariTabs.flattened(windows).map(\.int32Value) == [10, 11, 12])
}

@Test func namesTheSitesOfWebPagesOnly() {
    let table = ProcessTable(
        processes: [
            10: RunningProcess(parent: 1, path: "/Applications/Safari.app/Contents/MacOS/Safari", bytes: 1),
            20: RunningProcess(parent: 10, path: "/WebKit.framework/com.apple.WebKit.WebContent", bytes: 5),
            30: RunningProcess(parent: 10, path: "/WebKit.framework/com.apple.WebKit.GPU", bytes: 3),
        ],
        responsiblePid: { _ in -1 },
        sites: [10: "a.example", 20: "b.example", 30: "c.example"]
    )
    #expect(table.usageByApp().first?.processes.map(\.site) == ["b.example", nil, nil])
}

@Test func groupsWebPagesBySite() {
    func page(_ pid: pid_t, _ site: String?, _ bytes: UInt64) -> ProcessUsage {
        ProcessUsage(pid: pid, parent: 1, startedAt: nil, path: "/a", part: "Web pages", site: site, bytes: bytes)
    }
    let app = AppUsage(name: "Safari", bytes: 100, processes: [
        page(1, "video.example", 50), page(2, "video.example", 20), page(3, nil, 30),
    ])
    #expect(app.parts == [
        AppPart(name: "video.example", processCount: 2, bytes: 70, largestBytes: 50),
        AppPart(name: "Web pages", processCount: 1, bytes: 30, largestBytes: 30),
    ])
}
