import Foundation
import Testing
@testable import BigfootCore

/// Uses a folder with real files, because only names of files that exist are shown.
final class LaunchDetailsTests {
    private static let files = [
        "server.js", "hook.js", "app.py", "app.pl", "app.rb", "index.php", "deploy.sh", "app.jar",
        "main.c", "main.o", "notes.txt", "secrets.env", "photos.zip",
    ]
    private static let executables = ["tool", "server.lua", "holiday.mov", "plugin.dylib"]

    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    init() throws {
        let manager = FileManager.default
        try manager.createDirectory(at: folder.appending(path: "lib"), withIntermediateDirectories: true)
        for name in Self.files + Self.executables {
            try Data().write(to: folder.appending(path: name))
        }
        for name in Self.executables {
            try manager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: path(of: name))
        }
        try manager.createSymbolicLink(atPath: path(of: "linked-tool"), withDestinationPath: "tool")
    }

    deinit {
        try? FileManager.default.removeItem(at: folder)
    }

    private func path(of name: String) -> String {
        folder.appending(path: name).path(percentEncoded: false)
    }

    private func name(_ arguments: [String], in folder: String?) -> String {
        ProcessPart.name(
            forPath: "/usr/bin/\(arguments[0])",
            launch: LaunchDetails(arguments: arguments, folder: folder)
        )
    }

    @Test(arguments: [
        (["node", "--inspect", "server.js", "--port=80"], "node server.js"),
        (["node", "server.js", "hook.js"], "node server.js"),
        (["node", "--require", "hook.js", "server.js"], "node server.js"),
        (["node", "--title", "hunter2", "server.js"], "node server.js"),
        (["node", "--title", "/hunter2/", "server.js"], "node server.js"),
        (["node", "linked-tool", "start"], "node linked-tool"),
        (["python3.12", "-X", "dev", "app.py"], "python3.12 app.py"),
        (["perl", "-I", "lib", "app.pl"], "perl app.pl"),
        (["ruby", "-rjson", "app.rb"], "ruby app.rb"),
        (["php", "-d", "memory_limit=1G", "index.php"], "php index.php"),
        (["java", "-Xmx4g", "-jar", "app.jar"], "java app.jar"),
        (["bash", "deploy.sh"], "bash deploy.sh"),
        (["lua", "server.lua"], "lua server.lua"),
        (["anything", "lib/../tool"], "anything tool"),
    ])
    func namesScriptsInAnyLanguage(arguments: [String], expected: String) {
        #expect(name(arguments, in: path(of: "")) == expected)
    }

    @Test(arguments: [
        ["node"],
        ["node", "hunter2"],
        ["node", "hunter2.js"],
        ["node", "/hunter2.js"],
        ["node", "--token=hunter2"],
        ["node", "-e", "login('hunter2')"],
        ["node", "--eval", "/hunter2/"],
        ["node", "--title", "/hunter2/"],
        ["python3", "-c", "/hunter2/"],
        ["python3", "-m", "hunter2"],
        ["perl", "-ne", "/hunter2/"],
        ["anything", "--new-option", "/hunter2/"],
        ["anything", ""],
        ["anything", "lib"],
    ])
    func neverShowsOtherArguments(arguments: [String]) {
        #expect(name(arguments, in: path(of: "")) == arguments[0])
    }

    @Test(arguments: [
        ["vim", "notes.txt"],
        ["unzip", "photos.zip"],
        ["source", "secrets.env"],
        ["ffmpeg", "holiday.mov"],
        ["clang", "main.c"],
        ["ld", "main.o"],
        ["swift-frontend", "-load-plugin", "plugin.dylib"],
    ])
    func neverShowsFilesThatAreNotScripts(arguments: [String]) {
        #expect(name(arguments, in: path(of: "")) == arguments[0])
    }

    @Test(arguments: [
        ("\(NSHomeDirectory())/Projects/my-api", "node in my-api"),
        (NSHomeDirectory(), "node"),
        ("\(NSHomeDirectory())/Library", "node"),
        ("\(NSHomeDirectory())/Library/Containers/chat/Data", "node"),
        ("/", "node"),
        ("/private/var/tmp", "node"),
        (nil, "node"),
    ])
    func fallsBackToTheProjectFolder(folder: String?, expected: String) {
        #expect(name(["node", "-e", "hunter2"], in: folder) == expected)
    }

    @Test func prefersTheScriptToTheFolder() {
        #expect(name(["node", path(of: "server.js")], in: "\(NSHomeDirectory())/Projects/my-api") == "node server.js")
    }

    @Test func ignoresRelativePathsWhenTheFolderIsUnknown() {
        #expect(name(["node", "server.js"], in: nil) == "node")
    }
}
