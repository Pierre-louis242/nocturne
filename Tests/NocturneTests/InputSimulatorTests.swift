import Testing
@testable import Nocturne

@Suite("InputSimulator")
struct InputSimulatorTests {
    @Test("hasAccessibilityPermission returns a boolean")
    func accessibilityCheck() {
        let _ = InputSimulator.hasAccessibilityPermission
    }

    @Test("secondsSinceLastInput returns a non-negative value")
    func idleQuery() {
        #expect(InputSimulator.secondsSinceLastInput() >= 0)
    }
}
