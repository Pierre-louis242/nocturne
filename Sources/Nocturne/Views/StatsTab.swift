import SwiftUI

struct StatsTab: View {
    @ObservedObject var state: NocturneState

    @State private var now = Date()
    private let refreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let dayNameFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f
    }()

    var body: some View {
        Form {
            Section("Today") {
                HStack(spacing: 24) {
                    VStack(alignment: .leading) {
                        Text("Current Session")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(currentSessionDuration))
                            .font(.title2)
                            .monospacedDigit()
                            .foregroundStyle(.blue)
                    }
                    VStack(alignment: .leading) {
                        Text("Today Total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(state.todayTotal + currentSessionDuration))
                            .font(.title2)
                            .monospacedDigit()
                            .foregroundStyle(.green)
                    }
                }
                .onReceive(refreshTimer) { self.now = $0 }
            }

            Section("Last 7 Days") {
                let days = last7Days()
                let maxValue = days.map(\.value).max() ?? 1

                ForEach(days, id: \.date) { day in
                    HStack(spacing: 8) {
                        Text(day.label)
                            .font(.system(size: 12, weight: .medium))
                            .frame(width: 32, alignment: .leading)

                        GeometryReader { geo in
                            let barWidth = day.value > 0
                                ? max(4, geo.size.width * CGFloat(day.value / maxValue))
                                : 0
                            RoundedRectangle(cornerRadius: 3)
                                .fill(day.isToday ? Color.blue : Color.blue.opacity(0.5))
                                .frame(width: barWidth, height: 16)
                                .frame(maxHeight: .infinity, alignment: .center)
                        }
                        .frame(height: 20)

                        Text(day.value > 0 ? formatDuration(day.value) : "—")
                            .font(.system(size: 12))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 50, alignment: .trailing)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var currentSessionDuration: TimeInterval {
        guard let start = state.sessionStart else { return 0 }
        return now.timeIntervalSince(start)
    }

    private struct DayEntry {
        let date: String
        let label: String
        let value: Double
        let isToday: Bool
    }

    private func last7Days() -> [DayEntry] {
        let calendar = Calendar.current
        let today = Date()
        let todayString = Self.dateFormatter.string(from: today)

        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let dateString = Self.dateFormatter.string(from: date)
            let isToday = dateString == todayString
            let value: Double
            if isToday {
                value = state.todayTotal + currentSessionDuration
            } else {
                value = state.dailyHistory[dateString] ?? 0
            }
            return DayEntry(
                date: dateString,
                label: Self.dayNameFormatter.string(from: date),
                value: value,
                isToday: isToday
            )
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }
}
