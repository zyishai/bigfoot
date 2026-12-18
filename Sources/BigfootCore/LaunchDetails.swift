import Darwin
import Foundation
import UniformTypeIdentifiers

/// How a process was started.
struct LaunchDetails {
    var arguments: [String] = []
    var folder: String?

    /// macOS only allows this for the user's own processes. Returns no details for others.
    static func read(of pid: pid_t) -> LaunchDetails {
        LaunchDetails(arguments: ProcessArguments.read(of: pid), folder: workingFolder(of: pid))
    }

    /// The name of the script the process runs.
    ///
    /// Arguments can contain passwords, so only names of script files that exist are used. A file that
    /// follows an option can belong to that option, so other files take priority.
    var script: String? {
        let scripts = arguments.indices.dropFirst().lazy.filter { isScript(arguments[$0]) }
        let script = scripts.first { !arguments[$0 - 1].hasPrefix("-") } ?? scripts.first
        return script.map { URL(filePath: arguments[$0]).lastPathComponent }
    }

    /// The name of the folder the process works in, if it's one of the user's own.
    var projectFolder: String? {
        let home = "\(NSHomeDirectory())/"
        guard let folder, folder.hasPrefix(home), !"\(folder)/".hasPrefix("\(home)Library/") else { return nil }
        return URL(filePath: folder).lastPathComponent
    }

    private func isScript(_ argument: String) -> Bool {
        guard let path = argument.hasPrefix("/") ? argument : folder.map({ "\($0)/\(argument)" }) else { return false }
        var info = stat()
        guard stat(path, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return false }
        let fileExtension = URL(filePath: path).pathExtension
        if Self.isKnown(fileExtension, as: .script) || Self.isRunnableArchive(fileExtension) { return true }
        let isExecutable = info.st_mode & (S_IXUSR | S_IXGRP | S_IXOTH) != 0
        return isExecutable && !Self.isKnown(fileExtension, as: .data)
    }

    /// Tells a program in a single file, such as "app.jar", from libraries, which macOS also counts as executable.
    private static func isRunnableArchive(_ fileExtension: String) -> Bool {
        isKnown(fileExtension, as: .executable) && isKnown(fileExtension, as: .archive)
    }

    /// Some extensions have several types. For example, "ts" is both a video and a script.
    private static func isKnown(_ fileExtension: String, as type: UTType) -> Bool {
        UTType(filenameExtension: fileExtension, conformingTo: type)?.isDeclared == true
    }

    private static func workingFolder(of pid: pid_t) -> String? {
        var info = proc_vnodepathinfo()
        let size = Int32(MemoryLayout<proc_vnodepathinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, size) == size else { return nil }
        return withUnsafeBytes(of: info.pvi_cdir.vip_path) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
    }
}
