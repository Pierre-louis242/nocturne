import Testing
import Foundation
@testable import Nocturne

@Suite("NocturneState")
struct NocturneStateTests {
    @Test("default values are correct")
    func defaults() {
        let keys = ["idleThreshold", "pauseOnBattery", "pauseBelowPercent",
                     "batteryThreshold", "scheduleEnabled", "scheduleStart",
                     "scheduleEnd", "scheduleWeekdays", "watchedApps",
                     "hotkeyKeyCode", "hotkeyModifiers", "todayTotal",
                     "todayDate", "dailyHistory"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }

        let state = NocturneState()
        #expect(state.idleThreshold == 30)
        #expect(state.pauseOnBattery == false)
        #expect(state.batteryThreshold == 20)
        #expect(state.scheduleStart == "09:00")
        #expect(state.scheduleEnd == "18:00")
        #expect(state.scheduleWeekdays == [2, 3, 4, 5, 6])
        #expect(state.watchedApps.isEmpty)
        #expect(state.hotkeyKeyCode == nil)
    }

    @Test("idleThreshold persists across instances")
    func idleThresholdPersistence() {
        UserDefaults.standard.removeObject(forKey: "idleThreshold")

        let first = NocturneState()
        first.idleThreshold = 45

        let second = NocturneState()
        #expect(second.idleThreshold == 45)
    }

    @Test("dailyHistory JSON round-trips correctly")
    func dailyHistoryRoundTrip() {
        UserDefaults.standard.removeObject(forKey: "dailyHistory")

        let state = NocturneState()
        state.dailyHistory = ["2026-04-20": 3600.0, "2026-04-19": 7200.0]

        let data = UserDefaults.standard.data(forKey: "dailyHistory")!
        let decoded = try! JSONDecoder().decode([String: Double].self, from: data)
        #expect(decoded["2026-04-20"] == 3600.0)
        #expect(decoded["2026-04-19"] == 7200.0)
    }

    @Test("showError sets and auto-clears lastError")
    func showErrorAutoClear() async throws {
        let state = NocturneState()
        state.showError("Test error")
        #expect(state.lastError == "Test error")

        try await Task.sleep(for: .seconds(6))
        #expect(state.lastError == nil)
    }
}
