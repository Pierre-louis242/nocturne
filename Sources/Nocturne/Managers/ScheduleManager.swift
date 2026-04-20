import Foundation

final class ScheduleManager {
    private let state: NocturneState
    private let notificationManager: NotificationManager
    private var timer: Timer?
    private var wasSchedulePaused = false

    var onShouldPause: (() -> Void)?
    var onShouldResume: (() -> Void)?

    init(state: NocturneState, notificationManager: NotificationManager) {
        self.state = state
        self.notificationManager = notificationManager
    }

    func start() {
        stop()
        timer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.check()
        }
        check()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func check() {
        guard state.scheduleEnabled else {
            if wasSchedulePaused {
                wasSchedulePaused = false
                onShouldResume?()
            }
            return
        }

        let inWindow = isCurrentTimeInSchedule()

        if !inWindow && !wasSchedulePaused {
            // Entering off-hours
            if state.isManualOverride {
                notificationManager.sendOverridePrompt(
                    title: "Nocturne",
                    body: "Outside scheduled hours. Keep Nocturne active?"
                )
            } else {
                wasSchedulePaused = true
                onShouldPause?()
            }
        } else if inWindow && wasSchedulePaused {
            // Entering active hours
            wasSchedulePaused = false
            onShouldResume?()
        }
    }

    /// Parse "HH:mm" string into total minutes since midnight. Returns nil for invalid input.
    static func parseTime(_ time: String) -> Int? {
        let parts = time.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]),
              (0...23).contains(hour),
              (0...59).contains(minute) else { return nil }
        return hour * 60 + minute
    }

    /// Check if a given time (in minutes since midnight) on a given weekday falls within the schedule.
    static func isInSchedule(
        nowMinutes: Int,
        weekday: Int,
        scheduleStart: String,
        scheduleEnd: String,
        scheduleWeekdays: [Int]
    ) -> Bool {
        guard scheduleWeekdays.contains(weekday) else { return false }
        guard let startMinutes = parseTime(scheduleStart),
              let endMinutes = parseTime(scheduleEnd) else { return true }

        if startMinutes <= endMinutes {
            return nowMinutes >= startMinutes && nowMinutes < endMinutes
        } else {
            return nowMinutes >= startMinutes || nowMinutes < endMinutes
        }
    }

    private func isCurrentTimeInSchedule() -> Bool {
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: now)
        let nowComponents = calendar.dateComponents([.hour, .minute], from: now)
        let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)

        return Self.isInSchedule(
            nowMinutes: nowMinutes,
            weekday: weekday,
            scheduleStart: state.scheduleStart,
            scheduleEnd: state.scheduleEnd,
            scheduleWeekdays: state.scheduleWeekdays
        )
    }
}
