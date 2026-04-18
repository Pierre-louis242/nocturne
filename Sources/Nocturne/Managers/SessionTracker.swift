import Foundation

final class SessionTracker {
    private let state: NocturneState

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    init(state: NocturneState) {
        self.state = state
        resetIfNewDay()
    }

    func sessionStarted() {
        resetIfNewDay()
        state.sessionStart = Date()
    }

    func sessionStopped() {
        guard let start = state.sessionStart else { return }
        let elapsed = Date().timeIntervalSince(start)
        state.todayTotal += elapsed
        state.dailyHistory[state.todayDate] = state.todayTotal
        pruneOldEntries()
        state.sessionStart = nil
    }

    /// Call periodically (e.g., on each ping) to detect midnight rollover.
    func checkMidnightRollover() {
        resetIfNewDay()
    }

    var currentSessionDuration: TimeInterval {
        guard let start = state.sessionStart else { return 0 }
        return Date().timeIntervalSince(start)
    }

    private func resetIfNewDay() {
        let today = Self.dateFormatter.string(from: Date())
        if state.todayDate != today {
            // Save yesterday's final total to history before resetting
            if !state.todayDate.isEmpty && state.todayTotal > 0 {
                state.dailyHistory[state.todayDate] = state.todayTotal
            }
            state.todayTotal = 0
            state.todayDate = today
            pruneOldEntries()
        }
    }

    private func pruneOldEntries() {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -7, to: Date())!
        let cutoffString = Self.dateFormatter.string(from: cutoff)
        state.dailyHistory = state.dailyHistory.filter { $0.key >= cutoffString }
    }
}
