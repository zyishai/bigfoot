import AppKit
import Carbon

/// Asks Safari which site each of its web processes is showing.
public enum SafariTabs {
    public enum Access: Sendable {
        case allowed, notAsked, denied, notRunning
    }

    private static let replyTimeout = 5.0
    private static let tabClass = code("bTab")
    private static let addressProperty = code("pURL")
    /// This property is hidden in Safari's scripting dictionary, so it can be missing in some versions.
    private static let pidProperty = code("wpid")

    /// Waits for the person's answer when `askIfNeeded` is true, so don't call it on the main thread.
    public static func access(askIfNeeded: Bool = false) -> Access {
        guard let safari = runningSafari(), let target = safari.aeDesc else { return .notRunning }
        let status = AEDeterminePermissionToAutomateTarget(target, typeWildCard, typeWildCard, askIfNeeded)
        switch Int(status) {
        case Int(noErr): return .allowed
        case errAEEventWouldRequireUserConsent: return .notAsked
        case errAEEventNotPermitted: return .denied
        default: return .notRunning
        }
    }

    /// Returns nothing without permission, or if Safari doesn't answer.
    static func sitesByProcess() -> [pid_t: String] {
        guard access() == .allowed, let safari = runningSafari(),
              let pids = valueOfEveryTab(pidProperty, in: safari),
              let addresses = valueOfEveryTab(addressProperty, in: safari)
        else { return [:] }
        return sites(pids: pids.map(\.int32Value), addresses: addresses.map { $0.stringValue ?? "" })
    }

    /// One process can show several tabs, so it can have several sites.
    static func sites(pids: [pid_t], addresses: [String]) -> [pid_t: String] {
        guard pids.count == addresses.count else { return [:] }
        var sites: [pid_t: Set<String>] = [:]
        for (pid, address) in zip(pids, addresses) where pid > 0 {
            guard let site = siteName(ofAddress: address) else { continue }
            sites[pid, default: []].insert(site)
        }
        return sites.mapValues { $0.sorted().joined(separator: ", ") }
    }

    /// Leaves out the rest of the address, which can contain private details.
    static func siteName(ofAddress address: String) -> String? {
        guard let parts = URLComponents(string: address), ["http", "https"].contains(parts.scheme),
              let host = parts.host, !host.isEmpty
        else { return nil }
        let name = host.hasPrefix("www.") ? String(host.dropFirst("www.".count)) : host
        return parts.port.map { "\(name):\($0)" } ?? name
    }

    /// Safari answers with one list of tabs per window.
    static func flattened(_ value: NSAppleEventDescriptor) -> [NSAppleEventDescriptor] {
        guard value.descriptorType == typeAEList else { return [value] }
        guard value.numberOfItems > 0 else { return [] }
        return (1...value.numberOfItems).compactMap(value.atIndex).flatMap(flattened)
    }

    /// Addressing Safari by its process never opens it.
    private static func runningSafari() -> NSAppleEventDescriptor? {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Safari").first
            .map { NSAppleEventDescriptor(processIdentifier: $0.processIdentifier) }
    }

    private static func valueOfEveryTab(
        _ property: OSType,
        in safari: NSAppleEventDescriptor
    ) -> [NSAppleEventDescriptor]? {
        let tabs = every(tabClass, in: every(OSType(cWindow), in: .null()))
        let value = object(OSType(cProperty), by: formPropertyID, .init(typeCode: property), in: tabs)
        let request = NSAppleEventDescriptor(
            eventClass: AEEventClass(kAECoreSuite),
            eventID: AEEventID(kAEGetData),
            targetDescriptor: safari,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        request.setParam(value, forKeyword: keyDirectObject)
        let reply = try? request.sendEvent(options: [.waitForReply, .neverInteract], timeout: replyTimeout)
        return reply?.paramDescriptor(forKeyword: keyDirectObject).map(flattened)
    }

    private static func every(_ type: OSType, in container: NSAppleEventDescriptor) -> NSAppleEventDescriptor {
        var all = OSType(kAEAll)
        let data = NSAppleEventDescriptor(descriptorType: typeAbsoluteOrdinal, bytes: &all, length: 4) ?? .null()
        return object(type, by: formAbsolutePosition, data, in: container)
    }

    private static func object(
        _ type: OSType,
        by form: Int,
        _ data: NSAppleEventDescriptor,
        in container: NSAppleEventDescriptor
    ) -> NSAppleEventDescriptor {
        let description = NSAppleEventDescriptor.record()
        description.setDescriptor(.init(typeCode: type), forKeyword: AEKeyword(keyAEDesiredClass))
        description.setDescriptor(.init(enumCode: OSType(form)), forKeyword: AEKeyword(keyAEKeyForm))
        description.setDescriptor(data, forKeyword: AEKeyword(keyAEKeyData))
        description.setDescriptor(container, forKeyword: AEKeyword(keyAEContainer))
        return description.coerce(toDescriptorType: typeObjectSpecifier) ?? .null()
    }

    private static func code(_ name: StaticString) -> OSType {
        "\(name)".utf8.reduce(0) { $0 << 8 | OSType($1) }
    }
}
