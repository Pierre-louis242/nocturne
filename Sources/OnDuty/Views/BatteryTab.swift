import SwiftUI

struct BatteryTab: View {
    @ObservedObject var state: OnDutyState

    var body: some View {
        Form {
            Section {
                Toggle("Pause on battery power", isOn: $state.pauseOnBattery)
                Text("Automatically pause when unplugged from AC power.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("Pause below battery threshold", isOn: $state.pauseBelowPercent)

                if state.pauseBelowPercent {
                    HStack {
                        Slider(
                            value: Binding(
                                get: { Double(state.batteryThreshold) },
                                set: { state.batteryThreshold = Int($0) }
                            ),
                            in: 5...50,
                            step: 5
                        )
                        Text("\(state.batteryThreshold)%")
                            .monospacedDigit()
                            .frame(width: 40, alignment: .trailing)
                    }
                }

                Text("Pause when battery drops below the set percentage.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding(.top, 8)
    }
}
