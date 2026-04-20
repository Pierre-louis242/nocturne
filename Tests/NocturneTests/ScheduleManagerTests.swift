import Testing
@testable import Nocturne

@Suite("ScheduleManager")
struct ScheduleManagerTests {
    @Test("parses valid time strings")
    func parseTimeValid() {
        #expect(ScheduleManager.parseTime("09:00") == 540)
        #expect(ScheduleManager.parseTime("00:00") == 0)
        #expect(ScheduleManager.parseTime("23:59") == 1439)
        #expect(ScheduleManager.parseTime("12:30") == 750)
    }

    @Test("rejects invalid time strings")
    func parseTimeInvalid() {
        #expect(ScheduleManager.parseTime("") == nil)
        #expect(ScheduleManager.parseTime("abc") == nil)
        #expect(ScheduleManager.parseTime("25:00") == nil)
        #expect(ScheduleManager.parseTime("12:60") == nil)
        #expect(ScheduleManager.parseTime("12") == nil)
        #expect(ScheduleManager.parseTime(":30") == nil)
    }

    @Test("returns true when inside schedule window")
    func inScheduleWindow() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 600, weekday: 2,
            scheduleStart: "09:00", scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == true)
    }

    @Test("returns false when outside schedule window")
    func outsideScheduleWindow() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 1200, weekday: 2,
            scheduleStart: "09:00", scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == false)
    }

    @Test("returns false on excluded weekday")
    func excludedWeekday() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 600, weekday: 1,
            scheduleStart: "09:00", scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == false)
    }

    @Test("handles overnight schedule")
    func overnightSchedule() {
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 1380, weekday: 2,
            scheduleStart: "22:00", scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == true)

        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 180, weekday: 2,
            scheduleStart: "22:00", scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == true)

        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 720, weekday: 2,
            scheduleStart: "22:00", scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == false)
    }

    @Test("boundary: exactly at start time is inside")
    func atStartTime() {
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 540, weekday: 2,
            scheduleStart: "09:00", scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == true)
    }

    @Test("boundary: exactly at end time is outside")
    func atEndTime() {
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 1080, weekday: 2,
            scheduleStart: "09:00", scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == false)
    }

    @Test("returns true when time parsing fails (fail-open)")
    func invalidTimeFailsOpen() {
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 600, weekday: 2,
            scheduleStart: "invalid", scheduleEnd: "18:00",
            scheduleWeekdays: [2]
        ) == true)
    }
}
