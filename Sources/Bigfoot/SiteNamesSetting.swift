import SwiftUI

struct SiteNamesSetting: View {
    let monitor: MemoryMonitor

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Toggle("Show Safari site names", isOn: isOn)
                .toggleStyle(.checkbox)
            if monitor.showsSites {
                Text("Also saved in snapshots. Can include private windows.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 20)
            }
        }
        if monitor.showsSites {
            switch monitor.siteAccess {
            case .notAsked: notice { Task { await monitor.askForSiteAccess() } }
            case .denied: notice(action: SystemSettings.openAutomation)
            case .allowed, .notRunning: EmptyView()
            }
        }
    }

    private var isOn: Binding<Bool> {
        Binding(
            get: { monitor.showsSites },
            set: { shows in
                monitor.showsSites = shows
                Task { shows ? await monitor.askForSiteAccess() : await monitor.refresh() }
            }
        )
    }

    private func notice(action: @escaping () -> Void) -> SettingNotice {
        SettingNotice(
            message: "Can't see Safari's tabs",
            symbolName: "eye.slash",
            buttonTitle: "Allow…",
            action: action
        )
    }
}
