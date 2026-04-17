import SwiftUI
import ServiceManagement

struct GeneralTab: View {
    @ObservedObject var state: OnDutyState
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    // Timer to refresh session duration display
    @State private var now = Date()
    private let refreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        setLaunchAtLogin(newValue)
                    }
            }

            Section("Ping Interval") {
                HStack {
                    Slider(
                        value: Binding(
                            get: { Double(state.pingInterval) },
                            set: { state.pingInterval = Int($0) }
                        ),
                        in: 10...120,
                        step: 1
                    )
                    Text("\(state.pingInterval)s")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }

            Section("Session Stats") {
                HStack(spacing: 24) {
                    VStack(alignment: .leading) {
                        Text("Current Session")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(currentSessionDuration))
                            .font(.title2)
                            .monospacedDigit()
                            .foregroundStyle(.blue)
                    }
                    VStack(alignment: .leading) {
                        Text("Today Total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(state.todayTotal + currentSessionDuration))
                            .font(.title2)
                            .monospacedDigit()
                            .foregroundStyle(.green)
                    }
                }
                .onReceive(refreshTimer) { self.now = $0 }
            }

            Section {
                Text("On Duty v2.0.0")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(.top, 8)
    }

    private var currentSessionDuration: TimeInterval {
        guard let start = state.sessionStart else { return 0 }
        return now.timeIntervalSince(start)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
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
        }
    }
}
