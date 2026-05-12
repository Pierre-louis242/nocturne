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

            Section("Idle Threshold") {
                HStack {
                    Slider(
                        value: Binding(
                            get: { Double(state.idleThreshold) },
                            set: { state.idleThreshold = Int($0) }
                        ),
                        in: 10...120
                    )
                    Text("\(state.idleThreshold)s")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
                Text("Nudge the system only after this many seconds of inactivity. While you're actively using the Mac, Nocturne stays silent.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
