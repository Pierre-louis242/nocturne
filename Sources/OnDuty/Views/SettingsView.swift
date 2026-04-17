import SwiftUI

struct SettingsView: View {
    @ObservedObject var state: OnDutyState
    var onHotkeyChanged: (() -> Void)?

    var body: some View {
        TabView {
            GeneralTab(state: state)
                .tabItem { Label("General", systemImage: "gearshape") }

            BatteryTab(state: state)
                .tabItem { Label("Battery", systemImage: "battery.75percent") }

            ScheduleTab(state: state)
                .tabItem { Label("Schedule", systemImage: "clock") }

            AppsTab(state: state)
                .tabItem { Label("Apps", systemImage: "app.badge") }

            HotkeyTab(state: state, onHotkeyChanged: onHotkeyChanged)
                .tabItem { Label("Hotkey", systemImage: "keyboard") }
        }
        .frame(width: 420, height: 380)
    }
}
