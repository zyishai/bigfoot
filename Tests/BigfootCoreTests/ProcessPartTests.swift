import Foundation
import Testing
@testable import BigfootCore

private let helper = "/Applications/Chat.app/Contents/Frameworks/Chat Helper.app/Contents/MacOS/Chat Helper"
private let webKit = "/System/Library/Frameworks/WebKit.framework/XPCServices"

@Test(arguments: [
    (["Chat Helper", "--type=renderer", "--lang=en"], "Web pages"),
    (["Chat Helper", "--type=renderer", "--extension-process"], "Extensions"),
    (["Chat Helper", "--type=gpu-process"], "Graphics"),
    (["Chat Helper", "--type=utility", "--utility-sub-type=network.mojom.NetworkService"], "Network"),
    (["Chat Helper", "--type=utility", "--utility-sub-type=audio.mojom.AudioService"], "Background services"),
    (["Chat Helper"], "Chat Helper"),
])
func namesChromiumHelpersByTheirJob(arguments: [String], expected: String) {
    #expect(ProcessPart.name(forPath: helper, launch: LaunchDetails(arguments: arguments)) == expected)
}

@Test(arguments: [
    ("com.apple.WebKit.WebContent", "Web pages"),
    ("com.apple.WebKit.GPU", "Graphics"),
    ("com.apple.WebKit.Networking", "Network"),
])
func namesSafariHelpersByTheirJob(executable: String, expected: String) {
    #expect(ProcessPart.name(forPath: "\(webKit)/\(executable)", launch: LaunchDetails()) == expected)
}

@Test(arguments: [
    ("/System/Library/QuickLook/com.apple.quicklook.ThumbnailsAgent", "ThumbnailsAgent"),
    ("/bin/zsh", "zsh"),
])
func namesOtherProcessesByTheirProgram(path: String, expected: String) {
    #expect(ProcessPart.name(forPath: path, launch: LaunchDetails()) == expected)
}

@Test func readsArgumentsWithoutTheEnvironment() {
    var count = Int32(2)
    var buffer = withUnsafeBytes(of: &count) { Array($0) }
    buffer += Array("/usr/bin/node\0\0\0\0node\0server.js\0SECRET=hunter2\0".utf8)
    #expect(ProcessArguments.parse(buffer) == ["node", "server.js"])
}

@Test func ignoresIncompleteArguments() {
    #expect(ProcessArguments.parse([1, 0]) == [])
}

@Test func readsArgumentsOfThisProcess() {
    #expect(ProcessArguments.read(of: getpid()) == CommandLine.arguments)
}

@Test func groupsProcessesWithTheSameJob() {
    func process(_ pid: pid_t, _ part: String, _ bytes: UInt64) -> ProcessUsage {
        ProcessUsage(pid: pid, parent: 1, startedAt: nil, path: "/a", part: part, bytes: bytes)
    }
    let app = AppUsage(name: "Browser", bytes: 100, processes: [
        process(1, "App itself", 20), process(2, "Web pages", 30), process(3, "Web pages", 50),
    ])
    #expect(app.parts == [
        AppPart(name: "Web pages", processCount: 2, bytes: 80, largestBytes: 50),
        AppPart(name: "App itself", processCount: 1, bytes: 20, largestBytes: 20),
    ])
}
