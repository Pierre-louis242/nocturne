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

    private static let dayLetterFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEEE"
        return f
    }()

    private static let fullDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEE"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            Divider()

            todaySection

            Divider()

            if hasAnyData {
                chartSection
            } else {
                emptyState
            }

            Spacer()
        }
        .padding(20)
        .onReceive(refreshTimer) { self.now = $0 }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Weekly Average")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(currentWeekAverage))
                    .font(.system(size: 28, weight: .bold))
                    .monospacedDigit()
            }

            Spacer()

            if let change = weeklyChange {
                HStack(spacing: 4) {
                    Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                        .font(.caption2)
                    Text("\(abs(change))% from last week")
                        .font(.caption)
                }
                .foregroundStyle(change >= 0 ? .green : .red)
                .padding(.top, 18)
            }
        }
    }

    // MARK: - Today

    private var todaySection: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Current Session")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(currentSessionDuration))
                    .font(.title3.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.blue)
                    .accessibilityValue(formatDurationAccessible(currentSessionDuration))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Today Total")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(state.todayTotal + currentSessionDuration))
                    .font(.title3.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.green)
                    .accessibilityValue(formatDurationAccessible(state.todayTotal + currentSessionDuration))
            }
        }
    }

    // MARK: - Chart

    private var chartSection: some View {
        let days = last7Days()
        let maxValue = max(days.map(\.value).max() ?? 1, 1)
        let avgValue = currentWeekAverage

        return VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(days, id: \.date) { day in
                        VStack(spacing: 4) {
                            GeometryReader { geo in
                                let barHeight = day.value > 0
                                    ? max(4, geo.size.height * CGFloat(day.value / maxValue))
                                    : 0
                                VStack {
                                    Spacer()
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(day.isToday ? Color.blue : Color.blue.opacity(0.5))
                                        .frame(height: barHeight)
                                }
                            }

                            Text(day.label)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement()
                        .accessibilityLabel("\(day.fullName): \(formatDurationAccessible(day.value))")
                    }
                }

                VStack(alignment: .trailing) {
                    Text(formatDurationShort(maxValue))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("0")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                    Text("")
                        .font(.system(size: 10))
                }
                .frame(width: 30)
            }
            .frame(height: 120)
            .overlay(
                avgValue > 0 ? AnyView(
                    GeometryReader { geo in
                        let yOffset = geo.size.height * (1 - CGFloat(avgValue / maxValue))
                        HStack(spacing: 0) {
                            DashedLine()
                                .stroke(Color.green, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                .frame(height: 1)
                            Text("avg")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.green)
                                .padding(.leading, 2)
                        }
                        .offset(y: yOffset)
                    }
                    .padding(.bottom, 18)
                ) : AnyView(EmptyView())
            )
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("No activity recorded yet")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Start a session to see your stats")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Data

    private var currentSessionDuration: TimeInterval {
        guard let start = state.sessionStart else { return 0 }
        return now.timeIntervalSince(start)
    }

    private var hasAnyData: Bool {
        !state.dailyHistory.isEmpty || state.todayTotal > 0 || state.sessionStart != nil
    }

    private var currentWeekAverage: Double {
        let days = last7Days()
        let total = days.map(\.value).reduce(0, +)
        let activeDays = days.filter { $0.value > 0 }.count
        return activeDays > 0 ? total / Double(activeDays) : 0
    }

    private var weeklyChange: Int? {
        let thisWeekAvg = currentWeekAverage
        let lastWeekDays = previousWeekDays()
        let lastWeekActiveDays = lastWeekDays.filter { $0 > 0 }.count
        guard lastWeekActiveDays > 0 else { return nil }
        let lastWeekAvg = lastWeekDays.reduce(0, +) / Double(lastWeekActiveDays)
        guard lastWeekAvg > 0 else { return nil }
        let change = ((thisWeekAvg - lastWeekAvg) / lastWeekAvg) * 100
        return Int(change)
    }

    private struct DayEntry {
        let date: String
        let label: String
        let fullName: String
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
                label: Self.dayLetterFormatter.string(from: date),
                fullName: Self.fullDayFormatter.string(from: date),
                value: value,
                isToday: isToday
            )
        }
    }

    private func previousWeekDays() -> [Double] {
        let calendar = Calendar.current
        let today = Date()
        return (7..<14).map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let dateString = Self.dateFormatter.string(from: date)
            return state.dailyHistory[dateString] ?? 0
        }
    }

    // MARK: - Formatting

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func formatDurationShort(_ seconds: Double) -> String {
        let hours = seconds / 3600
        if hours >= 1 {
            return "\(Int(hours))h"
        }
        return "\(Int(seconds / 60))m"
    }

    private func formatDurationAccessible(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours) hours \(minutes) minutes"
        }
        return "\(minutes) minutes"
    }
}

// MARK: - Dashed Line Shape

private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
