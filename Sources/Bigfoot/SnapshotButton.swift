import AppKit
import SwiftUI

struct SnapshotButton: View {
    let monitor: MemoryMonitor
    @State private var saveFailed = false

    var body: some View {
        Button("Save Snapshot") {
            Task {
                if let file = await monitor.saveSnapshot() {
                    saveFailed = false
                    NSWorkspace.shared.activateFileViewerSelecting([file])
                } else {
                    saveFailed = true
                }
            }
        }
        .help("Saves the memory use of every app and process, and shows the file in Finder.")
        if saveFailed {
            Text("Couldn't save").font(.callout).foregroundStyle(.secondary)
        }
    }
}
