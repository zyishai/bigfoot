import ServiceManagement
import SwiftUI

struct LoginToggle: View {
    @State private var opensAtLogin = Self.isEnabled

    var body: some View {
        Toggle("Open at login", isOn: Binding(get: { opensAtLogin }, set: { update($0) }))
            .toggleStyle(.checkbox)
            .onPanelOpen { opensAtLogin = Self.isEnabled }
    }

    private static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    private func update(_ shouldOpen: Bool) {
        let service = SMAppService.mainApp
        do {
            try shouldOpen ? service.register() : service.unregister()
        } catch {
            NSLog("Could not change the login setting: \(error.localizedDescription)")
        }
        if shouldOpen && service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
        opensAtLogin = Self.isEnabled
    }
}
