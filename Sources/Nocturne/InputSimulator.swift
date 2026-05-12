import CoreGraphics
import ApplicationServices

final class InputSimulator {
    /// Returns true if Accessibility permission is currently granted.
    static var hasAccessibilityPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Prompt for Accessibility permission if not already granted.
    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    /// Post a mouse-moved event at the cursor's current position. The cursor
    /// does not visibly move; the system sees activity, which is enough to
    /// keep idle timers (e.g. Teams' "away" detection) from firing.
    /// Silently does nothing if the event can't be created (no permission).
    static func nudge() {
        let position = CGEvent(source: nil)?.location ?? .zero
        let move = CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: position,
            mouseButton: .left
        )
        move?.post(tap: .cghidEventTap)
    }

    /// Seconds since the user last produced any input (mouse or keyboard),
    /// across all event sources. Returns the minimum across the event types
    /// we care about so any kind of activity resets the clock.
    static func secondsSinceLastInput() -> TimeInterval {
        let types: [CGEventType] = [
            .mouseMoved, .leftMouseDown, .rightMouseDown,
            .otherMouseDown, .keyDown, .scrollWheel,
        ]
        return types
            .map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }
            .min() ?? .infinity
    }
}
