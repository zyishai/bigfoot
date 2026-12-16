import AppKit

@MainActor
enum StatusIcon {
    static func image(for status: MemoryMonitor.Status) -> NSImage {
        switch status {
        case .normal: footprint
        case .overLimit: warning
        case .failed: fadedFootprint
        }
    }

    private static let footprint = NSImage(named: "FootprintTemplate") ?? NSImage()

    private static let fadedFootprint: NSImage = {
        let image = NSImage(size: footprint.size, flipped: false) { area in
            footprint.draw(in: area, from: .zero, operation: .sourceOver, fraction: 0.4)
            return true
        }
        image.isTemplate = true
        return image
    }()

    private static let warning: NSImage = {
        let style = NSImage.SymbolConfiguration(pointSize: 15, weight: .regular)
            .applying(.init(paletteColors: [.white, .systemOrange]))
        let symbol = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: nil)
        let image = symbol?.withSymbolConfiguration(style) ?? footprint
        image.isTemplate = false
        return image
    }()
}
