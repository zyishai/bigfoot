import SwiftUI

@main
struct BigfootApp: App {
    @State private var monitor: MemoryMonitor

    init() {
        let monitor = MemoryMonitor(notifier: Notifier())
        monitor.start()
        _monitor = State(initialValue: monitor)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuPanel(monitor: monitor)
        } label: {
            Image(nsImage: StatusIcon.image(for: monitor.status))
                .accessibilityLabel(monitor.status.accessibilityLabel)
        }
        .menuBarExtraStyle(.window)
        .windowResizability(.contentSize)
    }
}
