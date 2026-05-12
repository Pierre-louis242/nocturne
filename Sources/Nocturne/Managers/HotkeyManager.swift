import CoreGraphics
import Foundation

final class HotkeyManager {
    private let state: NocturneState
    private var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?

    var onToggle: (() -> Void)?

    init(state: NocturneState) {
        self.state = state
    }

    func start() {
        stop()

        guard state.hotkeyKeyCode != nil else {
            state.hotkeyIsListening = false
            return
        }

        let mask: CGEventMask = (1 << CGEventType.keyDown.rawValue)

        let callback: CGEventTapCallBack = { proxy, type, event, refcon in
            guard let refcon else { return Unmanaged.passRetained(event) }
            let manager = Unmanaged<HotkeyManager>.fromOpaque(refcon).takeUnretainedValue()

            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let tap = manager.eventTap {
                    CGEvent.tapEnable(tap: tap, enable: true)
                }
                return Unmanaged.passRetained(event)
            }

            guard type == .keyDown,
                  let expectedKeyCode = manager.state.hotkeyKeyCode else {
                return Unmanaged.passRetained(event)
            }

            let keyCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
            let flags = event.flags

            let expectedModifiers = CGEventFlags(rawValue: UInt64(manager.state.hotkeyModifiers ?? 0))
            let relevantFlags: CGEventFlags = [.maskCommand, .maskShift, .maskAlternate, .maskControl]
            let currentRelevant = flags.intersection(relevantFlags)
            let expectedRelevant = expectedModifiers.intersection(relevantFlags)

            if keyCode == expectedKeyCode && currentRelevant == expectedRelevant {
                DispatchQueue.main.async {
                    manager.state.hotkeyLastTriggered = Date()
                    manager.onToggle?()
                }
                return nil // consume the event
            }

            return Unmanaged.passRetained(event)
        }

        let refcon = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: refcon
        ) else {
            state.hotkeyIsListening = false
            state.showError("Hotkey requires Accessibility permission — check System Settings")
            return
        }

        eventTap = tap
        runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)

        if let source = runLoopSource {
            CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
            CGEvent.tapEnable(tap: tap, enable: true)
            state.hotkeyIsListening = true
        }
    }

    func stop() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
            }
            eventTap = nil
            runLoopSource = nil
        }
        state.hotkeyIsListening = false
    }

    func restart() {
        stop()
        start()
    }
}
