import Testing
import Foundation
@testable import Nocturne

@Suite("SessionTracker")
struct SessionTrackerTests {
    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    @Test("keeps entries within retention window")
    func keepRecentEntries() {
        let today = Date()
        let history: [String: Double] = [
            Self.formatter.string(from: today): 3600,
            Self.formatter.string(from: Calendar.current.date(byAdding: .day, value: -1, to: today)!): 7200,
            Self.formatter.string(from: Calendar.current.date(byAdding: .day, value: -13, to: today)!): 1800,
        ]
        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 3)
    }

    @Test("removes entries older than retention window")
    func removeOldEntries() {
        let today = Date()
        let history: [String: Double] = [
            Self.formatter.string(from: today): 3600,
            Self.formatter.string(from: Calendar.current.date(byAdding: .day, value: -15, to: today)!): 7200,
            Self.formatter.string(from: Calendar.current.date(byAdding: .day, value: -30, to: today)!): 1800,
        ]
        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 1)
        #expect(pruned[Self.formatter.string(from: today)] == 3600)
    }

    @Test("handles empty history")
    func emptyHistory() {
        let pruned = SessionTracker.pruneHistory([:], keepDays: 14)
        #expect(pruned.isEmpty)
    }

    @Test("boundary: entry exactly at cutoff is kept")
    func exactCutoff() {
        let today = Date()
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -14, to: today)!
        let cutoffString = Self.formatter.string(from: cutoffDate)
        let history: [String: Double] = [cutoffString: 3600]
        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 1)
    }
}
