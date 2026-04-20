import SwiftUI

struct ScheduleTab: View {
    @ObservedObject var state: NocturneState

    private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]
    private let dayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
    // Calendar weekday: 1=Sun, 2=Mon, ..., 7=Sat
    private let dayIndices = [1, 2, 3, 4, 5, 6, 7]

    var body: some View {
        Form {
            Section {
                Toggle("Enable schedule", isOn: $state.scheduleEnabled)
            }

            if state.scheduleEnabled {
                Section("Active Hours") {
                    DatePicker("Start", selection: Binding(
                        get: { Self.timeStringToDate(state.scheduleStart) },
                        set: { state.scheduleStart = Self.dateToTimeString($0) }
                    ), displayedComponents: .hourAndMinute)

                    DatePicker("End", selection: Binding(
                        get: { Self.timeStringToDate(state.scheduleEnd) },
                        set: { state.scheduleEnd = Self.dateToTimeString($0) }
                    ), displayedComponents: .hourAndMinute)
                }

                Section("Active Days") {
                    HStack(spacing: 8) {
                        ForEach(Array(zip(dayIndices, dayLabels)), id: \.0) { index, label in
                            Button {
                                toggleWeekday(index)
                            } label: {
                                Text(label)
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(width: 32, height: 32)
                                    .background(
                                        state.scheduleWeekdays.contains(index)
                                            ? Color.blue
                                            : Color.gray.opacity(0.2)
                                    )
                                    .foregroundStyle(
                                        state.scheduleWeekdays.contains(index)
                                            ? .white
                                            : .primary
                                    )
                                    .clipShape(Circle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(dayNames[index - 1])
                            .accessibilityValue(state.scheduleWeekdays.contains(index) ? "active" : "inactive")
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
            }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private static func timeStringToDate(_ time: String) -> Date {
        timeFormatter.date(from: time) ?? timeFormatter.date(from: "09:00")!
    }

    private static func dateToTimeString(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    private func toggleWeekday(_ day: Int) {
        if let idx = state.scheduleWeekdays.firstIndex(of: day) {
            state.scheduleWeekdays.remove(at: idx)
        } else {
            state.scheduleWeekdays.append(day)
            state.scheduleWeekdays.sort()
        }
    }
}
