import SwiftUI

enum SettingsTab: String, CaseIterable {
    case general = "General"
    case stats = "Stats"
    case battery = "Battery"
    case schedule = "Schedule"
    case apps = "Apps"
    case hotkey = "Hotkey"
}

struct SettingsView: View {
    @ObservedObject var state: NocturneState
    var onHotkeyChanged: (() -> Void)?
    @State private var selectedTab: SettingsTab = .general

    var body: some View {
        VStack(spacing: 0) {
            // Tab picker
            Picker("", selection: $selectedTab) {
                ForEach(SettingsTab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)

            // Tab content
            Group {
                switch selectedTab {
                case .general:
                    GeneralTab(state: state)
                case .stats:
                    StatsTab(state: state)
                case .battery:
                    BatteryTab(state: state)
                case .schedule:
                    ScheduleTab(state: state)
                case .apps:
                    AppsTab(state: state)
                case .hotkey:
                    HotkeyTab(state: state, onHotkeyChanged: onHotkeyChanged)
                }
            }
        }
        .frame(width: 420, height: 340)
    }
}
