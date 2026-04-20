import Testing
@testable import Nocturne

@Suite("BatteryMonitor")
struct BatteryMonitorTests {
    @Test("should pause when on battery and pauseOnBattery enabled")
    func pauseOnBattery() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true, pauseBelowPercent: false,
            batteryThreshold: 20, isOnBattery: true, currentCapacity: 80
        )
        #expect(reason == "Running on battery power")
    }

    @Test("should not pause when plugged in")
    func pluggedInNoPause() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true, pauseBelowPercent: false,
            batteryThreshold: 20, isOnBattery: false, currentCapacity: 80
        )
        #expect(reason == nil)
    }

    @Test("should pause when below threshold")
    func pauseBelowThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false, pauseBelowPercent: true,
            batteryThreshold: 20, isOnBattery: false, currentCapacity: 15
        )
        #expect(reason == "Battery at 15%")
    }

    @Test("should not pause when above threshold")
    func aboveThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false, pauseBelowPercent: true,
            batteryThreshold: 20, isOnBattery: false, currentCapacity: 50
        )
        #expect(reason == nil)
    }

    @Test("should pause at exactly threshold value")
    func atExactThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false, pauseBelowPercent: true,
            batteryThreshold: 20, isOnBattery: false, currentCapacity: 20
        )
        #expect(reason == "Battery at 20%")
    }

    @Test("should not pause when both settings disabled")
    func bothDisabled() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false, pauseBelowPercent: false,
            batteryThreshold: 20, isOnBattery: true, currentCapacity: 5
        )
        #expect(reason == nil)
    }

    @Test("pauseOnBattery takes precedence when both triggered")
    func bothTriggered() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true, pauseBelowPercent: true,
            batteryThreshold: 20, isOnBattery: true, currentCapacity: 10
        )
        #expect(reason == "Running on battery power")
    }
}
