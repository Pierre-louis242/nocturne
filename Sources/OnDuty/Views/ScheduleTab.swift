import SwiftUI

struct ScheduleTab: View {
    @ObservedObject var state: OnDutyState

    private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]
    // Calendar weekday: 1=Sun, 2=Mon, ..., 7=Sat
    private let dayIndices = [1, 2, 3, 4, 5, 6, 7]

    var body: some View {
        Form {
            Section {
                Toggle("Enable schedule", isOn: $state.scheduleEnabled)
            }

            if state.scheduleEnabled {
                Section("Active Hours") {
                    HStack {
                        Text("Start")
                        Spacer()
                        TextField("", text: $state.scheduleStart)
                            .frame(width: 60)
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.center)
                    }
                    HStack {
                        Text("End")
                        Spacer()
                        TextField("", text: $state.scheduleEnd)
                            .frame(width: 60)
                            .textFieldStyle(.roundedBorder)
                            .multilineTextAlignment(.center)
                    }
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
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .padding(.top, 8)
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
