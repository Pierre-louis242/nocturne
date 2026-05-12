import Foundation
import Combine

final class NocturneState: ObservableObject {
    // MARK: - Runtime State (not persisted)

    @Published var isActive = false
    @Published var isManualOverride = false
    @Published var lastNudge: Date?
    @Published var sessionStart: Date?
    @Published var notifiedThisOverride = false
    @Published var lastError: String?
    @Published var hotkeyIsListening = false
    @Published var hotkeyLastTriggered: Date?

    // MARK: - Persisted Settings

    @Published var idleThreshold: Int {
        didSet { UserDefaults.standard.set(idleThreshold, forKey: "idleThreshold") }
    }
    @Published var pauseOnBattery: Bool {
        didSet { UserDefaults.standard.set(pauseOnBattery, forKey: "pauseOnBattery") }
    }
    @Published var pauseBelowPercent: Bool {
        didSet { UserDefaults.standard.set(pauseBelowPercent, forKey: "pauseBelowPercent") }
    }
    @Published var batteryThreshold: Int {
        didSet { UserDefaults.standard.set(batteryThreshold, forKey: "batteryThreshold") }
    }
    @Published var scheduleEnabled: Bool {
        didSet { UserDefaults.standard.set(scheduleEnabled, forKey: "scheduleEnabled") }
    }
    @Published var scheduleStart: String {
        didSet { UserDefaults.standard.set(scheduleStart, forKey: "scheduleStart") }
    }
    @Published var scheduleEnd: String {
        didSet { UserDefaults.standard.set(scheduleEnd, forKey: "scheduleEnd") }
    }
    @Published var scheduleWeekdays: [Int] {
        didSet { UserDefaults.standard.set(scheduleWeekdays, forKey: "scheduleWeekdays") }
    }
    @Published var watchedApps: [String] {
        didSet { UserDefaults.standard.set(watchedApps, forKey: "watchedApps") }
    }
    @Published var hotkeyKeyCode: Int? {
        didSet {
            if let code = hotkeyKeyCode {
                UserDefaults.standard.set(code, forKey: "hotkeyKeyCode")
            } else {
                UserDefaults.standard.removeObject(forKey: "hotkeyKeyCode")
            }
        }
    }
    @Published var hotkeyModifiers: Int? {
        didSet {
            if let mods = hotkeyModifiers {
                UserDefaults.standard.set(mods, forKey: "hotkeyModifiers")
            } else {
                UserDefaults.standard.removeObject(forKey: "hotkeyModifiers")
            }
        }
    }
    @Published var todayTotal: Double {
        didSet { UserDefaults.standard.set(todayTotal, forKey: "todayTotal") }
    }
    @Published var todayDate: String {
        didSet { UserDefaults.standard.set(todayDate, forKey: "todayDate") }
    }
    @Published var dailyHistory: [String: Double] {
        didSet {
            if let data = try? JSONEncoder().encode(dailyHistory) {
                UserDefaults.standard.set(data, forKey: "dailyHistory")
            }
        }
    }

    // MARK: - Init

    init() {
        let defaults = UserDefaults.standard

        self.idleThreshold = defaults.object(forKey: "idleThreshold") as? Int ?? 30
        self.pauseOnBattery = defaults.bool(forKey: "pauseOnBattery")
        self.pauseBelowPercent = defaults.bool(forKey: "pauseBelowPercent")
        self.batteryThreshold = defaults.object(forKey: "batteryThreshold") as? Int ?? 20
        self.scheduleEnabled = defaults.bool(forKey: "scheduleEnabled")
        self.scheduleStart = defaults.string(forKey: "scheduleStart") ?? "09:00"
        self.scheduleEnd = defaults.string(forKey: "scheduleEnd") ?? "18:00"
        self.scheduleWeekdays = defaults.array(forKey: "scheduleWeekdays") as? [Int] ?? [2, 3, 4, 5, 6]
        self.watchedApps = defaults.stringArray(forKey: "watchedApps") ?? []
        self.hotkeyKeyCode = defaults.object(forKey: "hotkeyKeyCode") as? Int
        self.hotkeyModifiers = defaults.object(forKey: "hotkeyModifiers") as? Int
        self.todayTotal = defaults.double(forKey: "todayTotal")
        self.todayDate = defaults.string(forKey: "todayDate") ?? ""
        if let data = defaults.data(forKey: "dailyHistory"),
           let history = try? JSONDecoder().decode([String: Double].self, from: data) {
            self.dailyHistory = history
        } else {
            self.dailyHistory = [:]
        }
    }

    // MARK: - Error Display

    func showError(_ message: String) {
        lastError = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            if self?.lastError == message {
                self?.lastError = nil
            }
        }
    }
}
