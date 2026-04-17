import CoreGraphics
import ApplicationServices

final class KeySimulator {
    /// F15 virtual key code
    private static let f15KeyCode: UInt16 = 0x71

    /// Prompt for Accessibility permission only on first launch ever.
    /// Subsequent launches skip the prompt — the user already knows.
    static func promptAccessibilityIfFirstLaunch() {
        let key = "hasPromptedAccessibility"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        UserDefaults.standard.set(true, forKey: key)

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
