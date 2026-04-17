import CoreGraphics
import ApplicationServices

final class KeySimulator {
    /// F15 virtual key code
    private static let f15KeyCode: UInt16 = 0x71

    /// Check if the app has Accessibility permission
    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Prompt the user for Accessibility permission if not already granted.
    /// Returns true if already granted.
    @discardableResult
    static func requestAccessibilityPermission() -> Bool {
        guard !AXIsProcessTrusted() else { return true }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Simulate an F15 key press (key-down + key-up).
    /// Does nothing if Accessibility permission is not granted.
    static func simulateF15() {
        guard hasAccessibilityPermission else { return }

        let keyDown = CGEvent(keyboardEventSource: nil, virtualKey: f15KeyCode, keyDown: true)
        let keyUp = CGEvent(keyboardEventSource: nil, virtualKey: f15KeyCode, keyDown: false)

        keyDown?.post(tap: .cghidEventTap)
        keyUp?.post(tap: .cghidEventTap)
    }
}
