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
            state.todayTotal = 0
            state.todayDate = today
        }
    }
}
