import Testing
@testable import Nocturne

@Suite("KeySimulator")
struct KeySimulatorTests {
    @Test("hasAccessibilityPermission returns a boolean")
    func accessibilityCheck() {
        let _ = KeySimulator.hasAccessibilityPermission
    }
}
