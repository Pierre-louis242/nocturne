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

    private func isCurrentTimeInSchedule() -> Bool {
        let calendar = Calendar.current
        let now = Date()

        // Check weekday
        let weekday = calendar.component(.weekday, from: now)
        guard state.scheduleWeekdays.contains(weekday) else { return false }

        // Parse start/end times
        guard let startMinutes = parseTime(state.scheduleStart),
              let endMinutes = parseTime(state.scheduleEnd) else { return true }

        let nowComponents = calendar.dateComponents([.hour, .minute], from: now)
        let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)

        if startMinutes <= endMinutes {
            return nowMinutes >= startMinutes && nowMinutes < endMinutes
        } else {
            // Overnight range (e.g., 22:00 - 06:00)
            return nowMinutes >= startMinutes || nowMinutes < endMinutes
        }
    }

    private func parseTime(_ time: String) -> Int? {
        let parts = time.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return nil }
        return hour * 60 + minute
    }
}
