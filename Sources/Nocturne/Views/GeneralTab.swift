import SwiftUI
import ServiceManagement

struct GeneralTab: View {
    @ObservedObject var state: NocturneState
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        setLaunchAtLogin(newValue)
                    }

                if let error = state.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("Ping Interval") {
                HStack {
                    Slider(
                        value: Binding(
                            get: { Double(state.pingInterval) },
                            set: { state.pingInterval = Int($0) }
                        ),
                        in: 10...120
                    )
                    Text("\(state.pingInterval)s")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            state.showError("Failed to update login item — try restarting the app")
        }
    }
}
