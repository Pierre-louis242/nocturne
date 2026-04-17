import Foundation
import IOKit.ps

final class BatteryMonitor {
    private let state: NocturneState
    private let notificationManager: NotificationManager
    private var timer: Timer?

    var onShouldPause: (() -> Void)?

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
        guard state.pauseOnBattery || state.pauseBelowPercent else { return }

        let snapshot = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        let sources = IOPSCopyPowerSourcesList(snapshot).takeRetainedValue() as [CFTypeRef]

        guard let source = sources.first,
              let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] else {
            return
        }

        let isOnBattery = (info[kIOPSPowerSourceStateKey] as? String) == kIOPSBatteryPowerValue
        let currentCapacity = info[kIOPSCurrentCapacityKey] as? Int ?? 100

        var shouldPause = false
        var reason = ""

        if state.pauseOnBattery && isOnBattery {
            shouldPause = true
            reason = "Running on battery power"
        }

        if state.pauseBelowPercent && currentCapacity <= state.batteryThreshold {
            shouldPause = true
            reason = "Battery at \(currentCapacity)%"
        }

        guard shouldPause else { return }

        if state.isManualOverride {
            notificationManager.sendOverridePrompt(
                title: "Nocturne",
                body: "\(reason). Keep Nocturne active?"
            )
        } else {
            onShouldPause?()
        }
    }
}
