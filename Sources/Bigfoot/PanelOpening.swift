import AppKit
import SwiftUI

extension View {
    /// Runs every time the menu bar panel opens. `onAppear` only fires the first time, because macOS keeps the panel's views alive.
    func onPanelOpen(perform action: @escaping () -> Void) -> some View {
        onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in action() }
    }
}
