import Foundation

/// Describes what a process does for its app, in words rather than program names.
enum ProcessPart {
    static let appItself = "App itself"
    static let webPages = "Web pages"
    private static let graphics = "Graphics"
    private static let network = "Network"

    private static let safariHelpers = [
        "com.apple.WebKit.WebContent": webPages,
        "com.apple.WebKit.GPU": graphics,
        "com.apple.WebKit.Networking": network,
    ]

    static func name(forPath path: String, launch: @autoclosure () -> LaunchDetails) -> String {
        let program = URL(filePath: path).lastPathComponent
        if let part = safariHelpers[program] { return part }
        let launch = launch()
        if program.contains(" Helper"), let part = chromiumPart(launch.arguments) { return part }
        let name = withoutReverseDomain(program)
        if let script = launch.script { return "\(name) \(script)" }
        if let folder = launch.projectFolder { return "\(name) in \(folder)" }
        return name
    }

    private static func chromiumPart(_ arguments: [String]) -> String? {
        guard let type = arguments.first(where: { $0.hasPrefix("--type=") }) else { return nil }
        switch type {
        case "--type=renderer": return arguments.contains("--extension-process") ? "Extensions" : webPages
        case "--type=gpu-process": return graphics
        default: return arguments.contains { $0.hasSuffix(".NetworkService") } ? network : "Background services"
        }
    }

    private static func withoutReverseDomain(_ program: String) -> String {
        guard program.hasPrefix("com."), let name = program.split(separator: ".").last else { return program }
        return String(name)
    }
}
