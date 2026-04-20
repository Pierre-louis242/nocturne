import CoreGraphics
import ApplicationServices

final class KeySimulator {
    /// F15 virtual key code
    private static let f15KeyCode: UInt16 = 0x71

    /// Returns true if Accessibility permission is currently granted.
    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Prompt for Accessibility permission if not already granted.
    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    /// Simulate an F15 key press (key-down + key-up).
    /// Silently does nothing if the event can't be created (no permission).
    static func simulateF15() {
        let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: f15KeyCode, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: f15KeyCode, keyDown: false)

        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
