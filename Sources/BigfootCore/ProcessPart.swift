import Foundation

/// Describes what a process does for its app, in words rather than program names.
enum ProcessPart {
    static let appItself = "App itself"
    private static let webPages = "Web pages"
    private static let graphics = "Graphics"
    private static let network = "Network"

    private static let safariHelpers = [
        "com.apple.WebKit.WebContent": webPages,
        "com.apple.WebKit.GPU": graphics,
        "com.apple.WebKit.Networking": network,
    ]
    private static let scriptRunners: Set<String> = ["node", "deno", "bun", "python", "ruby", "perl", "php", "java"]
    private static let scriptExtensions: Set<String> = [
        "js", "mjs", "cjs", "ts", "mts", "jsx", "tsx", "py", "rb", "pl", "php", "jar",
    ]
    private static let inlineCodeOptions: Set<String> = ["-c", "-e", "-p", "-r", "--eval", "--print"]

    static func name(forPath path: String, arguments: @autoclosure () -> [String]) -> String {
        let program = URL(filePath: path).lastPathComponent
        if let part = safariHelpers[program] { return part }
        if program.contains(" Helper") { return chromiumPart(arguments()) ?? program }
        if scriptRunners.contains(withoutVersion(program)) {
            return scriptName(arguments()).map { "\(program) \($0)" } ?? program
        }
        return withoutReverseDomain(program)
    }

    private static func chromiumPart(_ arguments: [String]) -> String? {
        guard let type = arguments.first(where: { $0.hasPrefix("--type=") }) else { return nil }
        switch type {
        case "--type=renderer": return arguments.contains("--extension-process") ? "Extensions" : webPages
        case "--type=gpu-process": return graphics
        default: return arguments.contains { $0.hasSuffix(".NetworkService") } ? network : "Background services"
        }
    }

    /// Returns only a script's file or module name, because other arguments can contain passwords.
    private static func scriptName(_ arguments: [String]) -> String? {
        var remaining = arguments.dropFirst()
        while let argument = remaining.popFirst() {
            if inlineCodeOptions.contains(argument) { return nil }
            if argument == "-m" { return remaining.first }
            if argument.hasPrefix("-") { continue }
            let file = URL(filePath: argument)
            let isScript = argument.hasPrefix("/") || scriptExtensions.contains(file.pathExtension)
            return isScript ? file.lastPathComponent : nil
        }
        return nil
    }

    /// Turns "python3.12" into "python".
    private static func withoutVersion(_ program: String) -> String {
        program.lowercased().trimmingCharacters(in: .decimalDigits.union(.punctuationCharacters))
    }

    private static func withoutReverseDomain(_ program: String) -> String {
        guard program.hasPrefix("com."), let name = program.split(separator: ".").last else { return program }
        return String(name)
    }
}
