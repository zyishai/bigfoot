import BigfootCore
import SwiftUI

struct MenuPanel: View {
    @Bindable var monitor: MemoryMonitor
    @AppStorage("visibleAppCount") private var visibleAppCount = 5

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            if monitor.lastCheckFailed {
                Text("Couldn't check memory. Trying again within 10 minutes.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if let snapshot = monitor.snapshot {
                UsageList(
                    apps: Array(snapshot.apps.prefix(visibleAppCount)),
                    snapshot: snapshot,
                    limitPercent: monitor.limitPercent
                )
            }
            Divider()
            LimitControl(limitPercent: $monitor.limitPercent)
            VisibleAppsPicker(count: $visibleAppCount)
            if !monitor.canNotify {
                NotificationsOffNotice()
            }
            LoginToggle()
            Divider()
            HStack {
                SnapshotButton(monitor: monitor)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(14)
        .frame(width: 350)
        .background(Color(nsColor: .windowBackgroundColor))
        .onPanelOpen { Task { await monitor.refresh() } }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Memory").font(.headline)
            Spacer()
            if let checkedAt = monitor.snapshot?.checkedAt {
                LastChecked(date: checkedAt)
            }
        }
    }
}

private struct LastChecked: View {
    let date: Date

    var body: some View {
        TimelineView(.periodic(from: date, by: 60)) { context in
            let minutes = Int(context.date.timeIntervalSince(date) / 60)
            Text(minutes < 1 ? "Checked now" : "Checked \(minutes) min ago")
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

private struct LimitControl: View {
    private static let step = 5.0

    @Binding var limitPercent: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Notify me above")
                Spacer()
                Text("\((limitPercent / 100).wholePercent) (\(limitSize))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: steppedLimit, in: MemoryMonitor.limitRange) {
                Text("Notify me above")
            }
            .labelsHidden()
            .accessibilityValue((limitPercent / 100).wholePercent)
        }
    }

    /// Snaps to whole steps without the tick marks that `Slider(value:in:step:)` draws.
    private var steppedLimit: Binding<Double> {
        Binding(
            get: { limitPercent },
            set: { limitPercent = ($0 / Self.step).rounded() * Self.step }
        )
    }

    private var limitSize: String {
        UInt64(Double(ProcessInfo.processInfo.physicalMemory) * limitPercent / 100).memorySize
    }
}

private struct VisibleAppsPicker: View {
    private static let choices = 3...10

    @Binding var count: Int

    var body: some View {
        HStack(spacing: 6) {
            Text("Show top")
            Picker("Number of apps to show", selection: $count) {
                ForEach(Self.choices, id: \.self) { Text("\($0)") }
            }
            .labelsHidden()
            .fixedSize()
            Text("apps")
        }
    }
}

private struct NotificationsOffNotice: View {
    var body: some View {
        HStack {
            Label("Notifications are off", systemImage: "bell.slash")
            Spacer()
            Button("Turn On…", action: Notifier.openSettings)
        }
        .font(.callout)
    }
}
