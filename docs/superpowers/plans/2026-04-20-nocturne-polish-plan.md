# Nocturne Polish Pass — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Production-harden Nocturne — fix version strings, add error handling, write unit tests, redesign the stats chart (Screen Time style), add accessibility, and ship documentation with MIT license.

**Architecture:** Foundation-first approach — fix code issues and centralize version (Phase 1), add tests to lock correctness (Phase 2), polish UI (Phase 3), then write docs that accurately describe the final product (Phase 4).

**Tech Stack:** Swift 5.9, SwiftUI, macOS 13+, Swift Testing framework (`@Test` macros), SPM

**Spec:** `docs/superpowers/specs/2026-04-20-nocturne-polish-design.md`

---

## Phase 1: Code Cleanup & Hardening

### Task 1: Version Centralization

**Files:**
- Modify: `Resources/Info.plist`
- Modify: `Sources/Nocturne/AppDelegate.swift:210`

- [ ] **Step 1: Update Info.plist version strings**

In `Resources/Info.plist`, change the version strings:

```xml
<key>CFBundleShortVersionString</key>
<string>2.1.0</string>
```

`CFBundleVersion` stays as `1` (build number).

- [ ] **Step 2: Read version from Bundle in AppDelegate**

In `Sources/Nocturne/AppDelegate.swift`, replace the hardcoded version string at line 210:

```swift
// Old:
let versionItem = NSMenuItem(title: "Nocturne v2.0.0", action: nil, keyEquivalent: "")

// New:
let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
let versionItem = NSMenuItem(title: "Nocturne v\(version)", action: nil, keyEquivalent: "")
```

- [ ] **Step 3: Update build scripts to read version from Info.plist**

In `scripts/bundle.sh`, after the `PROJECT_DIR` line (line 9), add version extraction:

```bash
# Read version from Info.plist
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Resources/Info.plist")
```

In `scripts/create-dmg.sh`, replace the hardcoded default version at line 4:

```bash
# Old:
VERSION="${1:-2.0.0}"

# New — read from Info.plist, allow override via arg:
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
PLIST_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Resources/Info.plist")
VERSION="${1:-$PLIST_VERSION}"
```

And remove the duplicate `SCRIPT_DIR`/`PROJECT_DIR` lines that follow (lines 5-6), since they're now above.

- [ ] **Step 4: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

Expected: Build succeeds.

- [ ] **Step 5: Commit**

```bash
git add Resources/Info.plist Sources/Nocturne/AppDelegate.swift scripts/bundle.sh scripts/create-dmg.sh
git commit -m "fix: centralize version string from Info.plist"
```

---

### Task 2: Error Display Pattern

**Files:**
- Modify: `Sources/Nocturne/NocturneState.swift`

- [ ] **Step 1: Add lastError property to NocturneState**

In `Sources/Nocturne/NocturneState.swift`, add to the "Runtime State" section (after line 10):

```swift
@Published var lastError: String?
```

- [ ] **Step 2: Add error setter with auto-clear**

Add a method at the bottom of the class (before the closing `}`):

```swift
// MARK: - Error Display

func showError(_ message: String) {
    lastError = message
    DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
        if self?.lastError == message {
            self?.lastError = nil
        }
    }
}
```

- [ ] **Step 3: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 4: Commit**

```bash
git add Sources/Nocturne/NocturneState.swift
git commit -m "feat: add lastError display pattern to NocturneState"
```

---

### Task 3: Error Handling Improvements

**Files:**
- Modify: `Sources/Nocturne/Views/GeneralTab.swift:35-45`
- Modify: `Sources/Nocturne/Managers/HotkeyManager.swift:57-64`
- Modify: `Sources/Nocturne/KeySimulator.swift`

- [ ] **Step 1: Add error feedback to GeneralTab**

In `Sources/Nocturne/Views/GeneralTab.swift`, update the `setLaunchAtLogin` method and add an error display:

```swift
struct GeneralTab: View {
    @ObservedObject var state: NocturneState
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { newValue in
                        setLaunchAtLogin(newValue)
                    }

                if let error = state.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("Ping Interval") {
                HStack {
                    Slider(
                        value: Binding(
                            get: { Double(state.pingInterval) },
                            set: { state.pingInterval = Int($0) }
                        ),
                        in: 10...120
                    )
                    Text("\(state.pingInterval)s")
                        .monospacedDigit()
                        .frame(width: 40, alignment: .trailing)
                }
            }
        }
        .formStyle(.grouped)
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
            state.showError("Failed to update login item — try restarting the app")
        }
    }
}
```

- [ ] **Step 2: Add error feedback to HotkeyManager**

In `Sources/Nocturne/Managers/HotkeyManager.swift`, update the failed tap creation (around line 57-64). The `init` needs access to state (it already has it). Replace the `guard let tap ... else { return }` block:

```swift
// Old:
guard let tap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: mask,
    callback: callback,
    userInfo: refcon
) else { return }

// New:
guard let tap = CGEvent.tapCreate(
    tap: .cgSessionEventTap,
    place: .headInsertEventTap,
    options: .defaultTap,
    eventsOfInterest: mask,
    callback: callback,
    userInfo: refcon
) else {
    state.showError("Hotkey requires Accessibility permission — check System Settings")
    return
}
```

- [ ] **Step 3: Add accessibility check helper to KeySimulator**

In `Sources/Nocturne/KeySimulator.swift`, add a static check method:

```swift
/// Returns true if Accessibility permission is currently granted.
static var hasAccessibilityPermission: Bool {
    AXIsProcessTrusted()
}
```

- [ ] **Step 4: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 5: Commit**

```bash
git add Sources/Nocturne/Views/GeneralTab.swift Sources/Nocturne/Managers/HotkeyManager.swift Sources/Nocturne/KeySimulator.swift
git commit -m "feat: add user-facing error messages for silent failures"
```

---

### Task 4: MenuBarIcon Comments

**Files:**
- Modify: `Sources/Nocturne/MenuBarIcon.swift`

- [ ] **Step 1: Add inline comments for crater positions**

In `Sources/Nocturne/MenuBarIcon.swift`, add comments to the crater draw calls in the `filled` block:

```swift
if filled {
    ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                              width: radius * 2, height: radius * 2))
    ctx.fillPath()

    ctx.setBlendMode(.clear)
    // Large crater: upper-left
    Self.drawCrater(ctx, x: center.x - 2.5, y: center.y + 2, radius: 2.2)
    // Medium crater: center-right
    Self.drawCrater(ctx, x: center.x + 2, y: center.y - 1.5, radius: 1.6)
    // Small crater: upper-center
    Self.drawCrater(ctx, x: center.x - 1, y: center.y - 3.5, radius: 1.3)
    // Tiny crater: lower-right
    Self.drawCrater(ctx, x: center.x + 3.5, y: center.y + 3, radius: 1.0)
} else {
    ctx.setLineWidth(1.4)
    ctx.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                              width: radius * 2, height: radius * 2))
    ctx.strokePath()

    // Large crater: upper-left
    Self.drawCrater(ctx, x: center.x - 2.5, y: center.y + 2, radius: 1.5)
    // Medium crater: center-right
    Self.drawCrater(ctx, x: center.x + 2, y: center.y - 1.5, radius: 1.1)
    // Small crater: upper-center
    Self.drawCrater(ctx, x: center.x - 1, y: center.y - 3.5, radius: 0.9)
    // Tiny crater: lower-right
    Self.drawCrater(ctx, x: center.x + 3.5, y: center.y + 3, radius: 0.7)
}
```

- [ ] **Step 2: Add accessibilityDescription to the NSImage**

At the bottom of the `moon` function, before `return image`, add:

```swift
// Old:
image.isTemplate = true
return image

// New:
image.isTemplate = true
image.accessibilityDescription = filled ? "Nocturne active" : "Nocturne inactive"
return image
```

- [ ] **Step 3: Commit**

```bash
git add Sources/Nocturne/MenuBarIcon.swift
git commit -m "fix: add crater comments and accessibility description to menu bar icon"
```

---

## Phase 2: Unit Tests

### Task 5: Testability Refactoring

**Files:**
- Modify: `Sources/Nocturne/Managers/ScheduleManager.swift`
- Modify: `Sources/Nocturne/Managers/SessionTracker.swift`
- Modify: `Sources/Nocturne/Managers/BatteryMonitor.swift`
- Modify: `Package.swift`

- [ ] **Step 1: Extract pure schedule logic**

In `Sources/Nocturne/Managers/ScheduleManager.swift`, make `parseTime` internal static and add a testable schedule check function. Replace the two private methods at the bottom (lines 59-88) with:

```swift
/// Parse "HH:mm" string into total minutes since midnight. Returns nil for invalid input.
static func parseTime(_ time: String) -> Int? {
    let parts = time.split(separator: ":")
    guard parts.count == 2,
          let hour = Int(parts[0]),
          let minute = Int(parts[1]),
          (0...23).contains(hour),
          (0...59).contains(minute) else { return nil }
    return hour * 60 + minute
}

/// Check if a given time (in minutes since midnight) on a given weekday falls within the schedule.
static func isInSchedule(
    nowMinutes: Int,
    weekday: Int,
    scheduleStart: String,
    scheduleEnd: String,
    scheduleWeekdays: [Int]
) -> Bool {
    guard scheduleWeekdays.contains(weekday) else { return false }
    guard let startMinutes = parseTime(scheduleStart),
          let endMinutes = parseTime(scheduleEnd) else { return true }

    if startMinutes <= endMinutes {
        return nowMinutes >= startMinutes && nowMinutes < endMinutes
    } else {
        // Overnight range (e.g., 22:00 - 06:00)
        return nowMinutes >= startMinutes || nowMinutes < endMinutes
    }
}

private func isCurrentTimeInSchedule() -> Bool {
    let calendar = Calendar.current
    let now = Date()
    let weekday = calendar.component(.weekday, from: now)
    let nowComponents = calendar.dateComponents([.hour, .minute], from: now)
    let nowMinutes = (nowComponents.hour ?? 0) * 60 + (nowComponents.minute ?? 0)

    return Self.isInSchedule(
        nowMinutes: nowMinutes,
        weekday: weekday,
        scheduleStart: state.scheduleStart,
        scheduleEnd: state.scheduleEnd,
        scheduleWeekdays: state.scheduleWeekdays
    )
}
```

- [ ] **Step 2: Extract pure session tracker logic**

In `Sources/Nocturne/Managers/SessionTracker.swift`, update `pruneOldEntries` to be a static testable function. Replace the private method at lines 54-59:

```swift
/// Remove entries older than `keepDays` from the given history dictionary.
static func pruneHistory(
    _ history: [String: Double],
    keepDays: Int,
    from date: Date = Date()
) -> [String: Double] {
    let calendar = Calendar.current
    let cutoff = calendar.date(byAdding: .day, value: -keepDays, to: date)!
    let cutoffString = dateFormatter.string(from: cutoff)
    return history.filter { $0.key >= cutoffString }
}

private func pruneOldEntries() {
    state.dailyHistory = Self.pruneHistory(state.dailyHistory, keepDays: 14)
}
```

Note: changed from 7 to 14 days to support the weekly comparison feature coming in Phase 3.

- [ ] **Step 3: Extract pure battery pause logic**

In `Sources/Nocturne/Managers/BatteryMonitor.swift`, add a static testable function before the `check()` method (around line 29):

```swift
/// Determine whether Nocturne should pause based on battery state and settings.
/// Returns the reason string if should pause, nil otherwise.
static func shouldPause(
    pauseOnBattery: Bool,
    pauseBelowPercent: Bool,
    batteryThreshold: Int,
    isOnBattery: Bool,
    currentCapacity: Int
) -> String? {
    if pauseOnBattery && isOnBattery {
        return "Running on battery power"
    }
    if pauseBelowPercent && currentCapacity <= batteryThreshold {
        return "Battery at \(currentCapacity)%"
    }
    return nil
}
```

Then update `check()` to use it. Replace lines 43-55 inside `check()`:

```swift
let shouldPause: Bool
let reason: String

if let pauseReason = Self.shouldPause(
    pauseOnBattery: state.pauseOnBattery,
    pauseBelowPercent: state.pauseBelowPercent,
    batteryThreshold: state.batteryThreshold,
    isOnBattery: isOnBattery,
    currentCapacity: currentCapacity
) {
    shouldPause = true
    reason = pauseReason
} else {
    return
}
```

- [ ] **Step 4: Add test target to Package.swift**

Replace the contents of `Package.swift`:

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Nocturne",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Nocturne",
            path: "Sources/Nocturne"
        ),
        .testTarget(
            name: "NocturneTests",
            dependencies: ["Nocturne"],
            path: "Tests/NocturneTests"
        )
    ]
)
```

- [ ] **Step 5: Create test directory**

```bash
mkdir -p /Users/Pierre-Louis/Local_Projects/on_duty/Tests/NocturneTests
```

- [ ] **Step 6: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 7: Commit**

```bash
git add Package.swift Sources/Nocturne/Managers/ScheduleManager.swift Sources/Nocturne/Managers/SessionTracker.swift Sources/Nocturne/Managers/BatteryMonitor.swift
git commit -m "refactor: extract testable pure functions from managers"
```

---

### Task 6: ScheduleManager Tests

**Files:**
- Create: `Tests/NocturneTests/ScheduleManagerTests.swift`

- [ ] **Step 1: Write tests**

Create `Tests/NocturneTests/ScheduleManagerTests.swift`:

```swift
import Testing
@testable import Nocturne

@Suite("ScheduleManager")
struct ScheduleManagerTests {
    // MARK: - parseTime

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

    // MARK: - isInSchedule

    @Test("returns true when inside schedule window")
    func inScheduleWindow() {
        // 10:00 on Monday (weekday 2), schedule 09:00-18:00 Mon-Fri
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 600,
            weekday: 2,
            scheduleStart: "09:00",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == true)
    }

    @Test("returns false when outside schedule window")
    func outsideScheduleWindow() {
        // 20:00 on Monday, schedule 09:00-18:00
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 1200,
            weekday: 2,
            scheduleStart: "09:00",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == false)
    }

    @Test("returns false on excluded weekday")
    func excludedWeekday() {
        // 10:00 on Sunday (weekday 1), schedule Mon-Fri only
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 600,
            weekday: 1,
            scheduleStart: "09:00",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == false)
    }

    @Test("handles overnight schedule (e.g. 22:00 - 06:00)")
    func overnightSchedule() {
        // 23:00 (1380 min) — should be in schedule
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 1380,
            weekday: 2,
            scheduleStart: "22:00",
            scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == true)

        // 03:00 (180 min) — should be in schedule
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 180,
            weekday: 2,
            scheduleStart: "22:00",
            scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == true)

        // 12:00 (720 min) — should be outside
        #expect(ScheduleManager.isInSchedule(
            nowMinutes: 720,
            weekday: 2,
            scheduleStart: "22:00",
            scheduleEnd: "06:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        ) == false)
    }

    @Test("boundary: exactly at start time is inside")
    func atStartTime() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 540,
            weekday: 2,
            scheduleStart: "09:00",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == true)
    }

    @Test("boundary: exactly at end time is outside")
    func atEndTime() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 1080,
            weekday: 2,
            scheduleStart: "09:00",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2, 3, 4, 5, 6]
        )
        #expect(result == false)
    }

    @Test("returns true when time parsing fails (fail-open)")
    func invalidTimeFailsOpen() {
        let result = ScheduleManager.isInSchedule(
            nowMinutes: 600,
            weekday: 2,
            scheduleStart: "invalid",
            scheduleEnd: "18:00",
            scheduleWeekdays: [2]
        )
        #expect(result == true)
    }
}
```

- [ ] **Step 2: Run tests to verify they pass**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test --filter ScheduleManagerTests 2>&1 | tail -20
```

Expected: All tests pass.

- [ ] **Step 3: Commit**

```bash
git add Tests/NocturneTests/ScheduleManagerTests.swift
git commit -m "test: add ScheduleManager unit tests for time parsing and schedule logic"
```

---

### Task 7: SessionTracker Tests

**Files:**
- Create: `Tests/NocturneTests/SessionTrackerTests.swift`

- [ ] **Step 1: Write tests**

Create `Tests/NocturneTests/SessionTrackerTests.swift`:

```swift
import Testing
import Foundation
@testable import Nocturne

@Suite("SessionTracker")
struct SessionTrackerTests {
    // MARK: - pruneHistory

    @Test("keeps entries within retention window")
    func keepRecentEntries() {
        let today = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        let history: [String: Double] = [
            formatter.string(from: today): 3600,
            formatter.string(from: Calendar.current.date(byAdding: .day, value: -1, to: today)!): 7200,
            formatter.string(from: Calendar.current.date(byAdding: .day, value: -13, to: today)!): 1800,
        ]

        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 3)
    }

    @Test("removes entries older than retention window")
    func removeOldEntries() {
        let today = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        let history: [String: Double] = [
            formatter.string(from: today): 3600,
            formatter.string(from: Calendar.current.date(byAdding: .day, value: -15, to: today)!): 7200,
            formatter.string(from: Calendar.current.date(byAdding: .day, value: -30, to: today)!): 1800,
        ]

        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 1)
        #expect(pruned[formatter.string(from: today)] == 3600)
    }

    @Test("handles empty history")
    func emptyHistory() {
        let pruned = SessionTracker.pruneHistory([:], keepDays: 14)
        #expect(pruned.isEmpty)
    }

    @Test("boundary: entry exactly at cutoff is kept")
    func exactCutoff() {
        let today = Date()
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -14, to: today)!
        let cutoffString = formatter.string(from: cutoffDate)

        let history: [String: Double] = [
            cutoffString: 3600,
        ]

        let pruned = SessionTracker.pruneHistory(history, keepDays: 14, from: today)
        #expect(pruned.count == 1)
    }
}
```

- [ ] **Step 2: Run tests**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test --filter SessionTrackerTests 2>&1 | tail -20
```

Expected: All tests pass.

- [ ] **Step 3: Commit**

```bash
git add Tests/NocturneTests/SessionTrackerTests.swift
git commit -m "test: add SessionTracker unit tests for history pruning"
```

---

### Task 8: BatteryMonitor & KeySimulator Tests

**Files:**
- Create: `Tests/NocturneTests/BatteryMonitorTests.swift`
- Create: `Tests/NocturneTests/KeySimulatorTests.swift`

- [ ] **Step 1: Write BatteryMonitor tests**

Create `Tests/NocturneTests/BatteryMonitorTests.swift`:

```swift
import Testing
@testable import Nocturne

@Suite("BatteryMonitor")
struct BatteryMonitorTests {
    @Test("should pause when on battery and pauseOnBattery is enabled")
    func pauseOnBattery() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true,
            pauseBelowPercent: false,
            batteryThreshold: 20,
            isOnBattery: true,
            currentCapacity: 80
        )
        #expect(reason == "Running on battery power")
    }

    @Test("should not pause when plugged in and pauseOnBattery is enabled")
    func pluggedInNoPause() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true,
            pauseBelowPercent: false,
            batteryThreshold: 20,
            isOnBattery: false,
            currentCapacity: 80
        )
        #expect(reason == nil)
    }

    @Test("should pause when below threshold")
    func pauseBelowThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false,
            pauseBelowPercent: true,
            batteryThreshold: 20,
            isOnBattery: false,
            currentCapacity: 15
        )
        #expect(reason == "Battery at 15%")
    }

    @Test("should not pause when above threshold")
    func aboveThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false,
            pauseBelowPercent: true,
            batteryThreshold: 20,
            isOnBattery: false,
            currentCapacity: 50
        )
        #expect(reason == nil)
    }

    @Test("should pause at exactly threshold value")
    func atExactThreshold() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false,
            pauseBelowPercent: true,
            batteryThreshold: 20,
            isOnBattery: false,
            currentCapacity: 20
        )
        #expect(reason == "Battery at 20%")
    }

    @Test("should not pause when both settings disabled")
    func bothDisabled() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: false,
            pauseBelowPercent: false,
            batteryThreshold: 20,
            isOnBattery: true,
            currentCapacity: 5
        )
        #expect(reason == nil)
    }

    @Test("pauseOnBattery takes precedence over threshold when both triggered")
    func bothTriggered() {
        let reason = BatteryMonitor.shouldPause(
            pauseOnBattery: true,
            pauseBelowPercent: true,
            batteryThreshold: 20,
            isOnBattery: true,
            currentCapacity: 10
        )
        #expect(reason == "Running on battery power")
    }
}
```

- [ ] **Step 2: Write KeySimulator tests**

Create `Tests/NocturneTests/KeySimulatorTests.swift`:

```swift
import Testing
@testable import Nocturne

@Suite("KeySimulator")
struct KeySimulatorTests {
    @Test("hasAccessibilityPermission returns a boolean")
    func accessibilityCheck() {
        // We can't control the permission state in tests, but we can verify
        // the property returns without crashing
        let _ = KeySimulator.hasAccessibilityPermission
    }
}
```

- [ ] **Step 3: Run all tests**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test 2>&1 | tail -25
```

Expected: All tests pass.

- [ ] **Step 4: Commit**

```bash
git add Tests/NocturneTests/BatteryMonitorTests.swift Tests/NocturneTests/KeySimulatorTests.swift
git commit -m "test: add BatteryMonitor and KeySimulator unit tests"
```

---

### Task 9: NocturneState Tests

**Files:**
- Create: `Tests/NocturneTests/NocturneStateTests.swift`

- [ ] **Step 1: Write tests**

Create `Tests/NocturneTests/NocturneStateTests.swift`:

```swift
import Testing
import Foundation
@testable import Nocturne

@Suite("NocturneState")
struct NocturneStateTests {
    @Test("default values are correct")
    func defaults() {
        // Clear relevant UserDefaults keys to test defaults
        let keys = ["pingInterval", "pauseOnBattery", "pauseBelowPercent",
                     "batteryThreshold", "scheduleEnabled", "scheduleStart",
                     "scheduleEnd", "scheduleWeekdays", "watchedApps",
                     "hotkeyKeyCode", "hotkeyModifiers", "todayTotal",
                     "todayDate", "dailyHistory"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }

        let state = NocturneState()
        #expect(state.pingInterval == 59)
        #expect(state.pauseOnBattery == false)
        #expect(state.batteryThreshold == 20)
        #expect(state.scheduleStart == "09:00")
        #expect(state.scheduleEnd == "18:00")
        #expect(state.scheduleWeekdays == [2, 3, 4, 5, 6])
        #expect(state.watchedApps.isEmpty)
        #expect(state.hotkeyKeyCode == nil)
    }

    @Test("dailyHistory JSON round-trips correctly")
    func dailyHistoryRoundTrip() {
        let keys = ["dailyHistory"]
        keys.forEach { UserDefaults.standard.removeObject(forKey: $0) }

        let state = NocturneState()
        state.dailyHistory = ["2026-04-20": 3600.0, "2026-04-19": 7200.0]

        // Read back from UserDefaults
        let data = UserDefaults.standard.data(forKey: "dailyHistory")!
        let decoded = try! JSONDecoder().decode([String: Double].self, from: data)
        #expect(decoded["2026-04-20"] == 3600.0)
        #expect(decoded["2026-04-19"] == 7200.0)
    }

    @Test("showError sets and auto-clears lastError")
    func showErrorAutoClear() async throws {
        let state = NocturneState()
        state.showError("Test error")
        #expect(state.lastError == "Test error")

        // Wait for auto-clear (5 seconds + buffer)
        try await Task.sleep(for: .seconds(6))
        #expect(state.lastError == nil)
    }
}
```

- [ ] **Step 2: Run tests**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test --filter NocturneStateTests 2>&1 | tail -20
```

Expected: All tests pass (the auto-clear test takes ~6 seconds).

- [ ] **Step 3: Commit**

```bash
git add Tests/NocturneTests/NocturneStateTests.swift
git commit -m "test: add NocturneState unit tests for defaults and persistence"
```

---

## Phase 3: UI Polish

### Task 10: Expand Daily History to 14 Days

**Files:**
- Modify: `Sources/Nocturne/Managers/SessionTracker.swift`

Note: The `pruneOldEntries` method was already updated to use 14 days in Task 5, Step 2. This task verifies that change and ensures existing 7-day data is preserved.

- [ ] **Step 1: Verify the pruning already uses 14 days**

Read `Sources/Nocturne/Managers/SessionTracker.swift` and confirm `pruneOldEntries()` calls `Self.pruneHistory(state.dailyHistory, keepDays: 14)`.

- [ ] **Step 2: Run tests to confirm nothing broke**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test 2>&1 | tail -10
```

Expected: All tests pass.

- [ ] **Step 3: No commit needed — already done in Task 5**

---

### Task 11: Stats Tab — Screen Time Style Redesign

**Files:**
- Modify: `Sources/Nocturne/Views/StatsTab.swift` (full rewrite)

- [ ] **Step 1: Rewrite StatsTab**

Replace the entire contents of `Sources/Nocturne/Views/StatsTab.swift`:

```swift
import SwiftUI

struct StatsTab: View {
    @ObservedObject var state: NocturneState

    @State private var now = Date()
    private let refreshTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static let dayLetterFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEEEE" // Single-letter day name
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header: Weekly Average + % change
            headerSection

            Divider()

            // Today's live stats
            todaySection

            Divider()

            // 7-day bar chart
            if hasAnyData {
                chartSection
            } else {
                emptyState
            }

            Spacer()
        }
        .padding(20)
        .onReceive(refreshTimer) { self.now = $0 }
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Weekly Average")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(currentWeekAverage))
                    .font(.system(size: 28, weight: .bold))
                    .monospacedDigit()
            }

            Spacer()

            if let change = weeklyChange {
                HStack(spacing: 4) {
                    Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                        .font(.caption2)
                    Text("\(abs(change))% from last week")
                        .font(.caption)
                }
                .foregroundStyle(change >= 0 ? .green : .red)
                .padding(.top, 18)
            }
        }
    }

    // MARK: - Today

    private var todaySection: some View {
        HStack(spacing: 24) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Current Session")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(currentSessionDuration))
                    .font(.title3.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.blue)
                    .accessibilityValue(formatDurationAccessible(currentSessionDuration))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Today Total")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(formatDuration(state.todayTotal + currentSessionDuration))
                    .font(.title3.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(.green)
                    .accessibilityValue(formatDurationAccessible(state.todayTotal + currentSessionDuration))
            }
        }
    }

    // MARK: - Chart

    private var chartSection: some View {
        let days = last7Days()
        let maxValue = max(days.map(\.value).max() ?? 1, 1)
        let avgValue = currentWeekAverage

        return VStack(spacing: 0) {
            // Bar chart with scale
            HStack(alignment: .bottom, spacing: 0) {
                // Bars
                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(days, id: \.date) { day in
                        VStack(spacing: 4) {
                            GeometryReader { geo in
                                let barHeight = day.value > 0
                                    ? max(4, geo.size.height * CGFloat(day.value / maxValue))
                                    : 0
                                VStack {
                                    Spacer()
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(day.isToday ? Color.blue : Color.blue.opacity(0.5))
                                        .frame(height: barHeight)
                                }
                            }

                            Text(day.label)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        .accessibilityElement()
                        .accessibilityLabel("\(day.fullName): \(formatDurationAccessible(day.value))")
                    }
                }

                // Scale labels
                VStack(alignment: .trailing) {
                    Text(formatDurationShort(maxValue))
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("0")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                    // Spacer for day labels below bars
                    Text("")
                        .font(.system(size: 10))
                }
                .frame(width: 30)
            }
            .frame(height: 120)
            .overlay(
                // Dashed average line
                avgValue > 0 ? AnyView(
                    GeometryReader { geo in
                        let yOffset = geo.size.height * (1 - CGFloat(avgValue / maxValue))
                        HStack(spacing: 0) {
                            DashedLine()
                                .stroke(Color.green, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                                .frame(height: 1)
                            Text("avg")
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(.green)
                                .padding(.leading, 2)
                        }
                        .offset(y: yOffset)
                    }
                    .padding(.bottom, 18) // Account for day label height
                ) : AnyView(EmptyView())
            )
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 8) {
            Text("No activity recorded yet")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Start a session to see your stats")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Data

    private var currentSessionDuration: TimeInterval {
        guard let start = state.sessionStart else { return 0 }
        return now.timeIntervalSince(start)
    }

    private var hasAnyData: Bool {
        !state.dailyHistory.isEmpty || state.todayTotal > 0 || state.sessionStart != nil
    }

    private var currentWeekAverage: Double {
        let days = last7Days()
        let total = days.map(\.value).reduce(0, +)
        let activeDays = days.filter { $0.value > 0 }.count
        return activeDays > 0 ? total / Double(activeDays) : 0
    }

    private var weeklyChange: Int? {
        let thisWeek = last7Days().map(\.value).reduce(0, +)
        let lastWeek = previousWeekTotal()
        guard lastWeek > 0 else { return nil }
        let change = ((thisWeek - lastWeek) / lastWeek) * 100
        return Int(change)
    }

    private struct DayEntry {
        let date: String
        let label: String
        let fullName: String
        let value: Double
        let isToday: Bool
    }

    private func last7Days() -> [DayEntry] {
        let calendar = Calendar.current
        let today = Date()
        let todayString = Self.dateFormatter.string(from: today)
        let fullDayFormatter = DateFormatter()
        fullDayFormatter.dateFormat = "EEEE"

        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let dateString = Self.dateFormatter.string(from: date)
            let isToday = dateString == todayString
            let value: Double
            if isToday {
                value = state.todayTotal + currentSessionDuration
            } else {
                value = state.dailyHistory[dateString] ?? 0
            }
            return DayEntry(
                date: dateString,
                label: Self.dayLetterFormatter.string(from: date),
                fullName: fullDayFormatter.string(from: date),
                value: value,
                isToday: isToday
            )
        }
    }

    private func previousWeekTotal() -> Double {
        let calendar = Calendar.current
        let today = Date()
        return (7..<14).reduce(0.0) { total, offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let dateString = Self.dateFormatter.string(from: date)
            return total + (state.dailyHistory[dateString] ?? 0)
        }
    }

    // MARK: - Formatting

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func formatDurationShort(_ seconds: Double) -> String {
        let hours = seconds / 3600
        if hours >= 1 {
            return "\(Int(hours))h"
        }
        return "\(Int(seconds / 60))m"
    }

    private func formatDurationAccessible(_ seconds: TimeInterval) -> String {
        let totalSeconds = Int(seconds)
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60
        if hours > 0 {
            return "\(hours) hours \(minutes) minutes"
        }
        return "\(minutes) minutes"
    }
}

// MARK: - Dashed Line Shape

private struct DashedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
```

- [ ] **Step 2: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 3: Run tests to confirm nothing broke**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test 2>&1 | tail -10
```

- [ ] **Step 4: Commit**

```bash
git add Sources/Nocturne/Views/StatsTab.swift
git commit -m "feat: redesign Stats tab with Screen Time-style chart and weekly comparison"
```

---

### Task 12: Accessibility Labels

**Files:**
- Modify: `Sources/Nocturne/Views/ScheduleTab.swift`
- Modify: `Sources/Nocturne/Views/HotkeyTab.swift`

Note: StatsTab accessibility was added in Task 11. MenuBarIcon accessibility was added in Task 4.

- [ ] **Step 1: Add accessibility labels to ScheduleTab weekday buttons**

In `Sources/Nocturne/Views/ScheduleTab.swift`, update the weekday button in the `ForEach` closure. The full day names are needed. Add a `dayNames` array at the top of the struct:

```swift
// Old:
private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]

// New:
private let dayLabels = ["S", "M", "T", "W", "T", "F", "S"]
private let dayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
```

Then update the Button in the `ForEach` to add accessibility:

```swift
Button {
    toggleWeekday(index)
} label: {
    Text(label)
        .font(.system(size: 13, weight: .medium))
        .frame(width: 32, height: 32)
        .background(
            state.scheduleWeekdays.contains(index)
                ? Color.blue
                : Color.gray.opacity(0.2)
        )
        .foregroundStyle(
            state.scheduleWeekdays.contains(index)
                ? .white
                : .primary
        )
        .clipShape(Circle())
}
.buttonStyle(.plain)
.accessibilityLabel(dayNames[index - 1])
.accessibilityValue(state.scheduleWeekdays.contains(index) ? "active" : "inactive")
```

Note: `index - 1` because Calendar weekdays are 1-indexed (1=Sun) but the array is 0-indexed.

- [ ] **Step 2: Add accessibility to HotkeyTab**

In `Sources/Nocturne/Views/HotkeyTab.swift`, add accessibility to the recording button area. In the `else` branch (non-recording state, around line 30):

```swift
// Old:
Button {
    isRecording = true
} label: {
    Text(hotkeyDisplayString)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.gray.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 6))
}
.buttonStyle(.plain)

// New:
Button {
    isRecording = true
} label: {
    Text(hotkeyDisplayString)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.gray.opacity(0.15))
        .clipShape(RoundedRectangle(cornerRadius: 6))
}
.buttonStyle(.plain)
.accessibilityLabel("Record keyboard shortcut")
.accessibilityValue(state.hotkeyKeyCode != nil ? hotkeyDisplayString : "No shortcut set")
```

And add accessibility to the recording state text (around line 23):

```swift
// Old:
Text("Press a key combo...")
    .foregroundStyle(.blue)
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .background(Color.blue.opacity(0.1))
    .clipShape(RoundedRectangle(cornerRadius: 6))

// New:
Text("Press a key combo...")
    .foregroundStyle(.blue)
    .padding(.horizontal, 12)
    .padding(.vertical, 6)
    .background(Color.blue.opacity(0.1))
    .clipShape(RoundedRectangle(cornerRadius: 6))
    .accessibilityLabel("Recording keyboard shortcut, press a key combination")
```

- [ ] **Step 3: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 4: Commit**

```bash
git add Sources/Nocturne/Views/ScheduleTab.swift Sources/Nocturne/Views/HotkeyTab.swift
git commit -m "feat: add accessibility labels to schedule and hotkey tabs"
```

---

### Task 13: Empty States & Countdown Polish

**Files:**
- Modify: `Sources/Nocturne/Views/AppsTab.swift:17-20`
- Modify: `Sources/Nocturne/Views/CountdownView.swift:45`

- [ ] **Step 1: Update AppsTab empty state**

In `Sources/Nocturne/Views/AppsTab.swift`, replace the empty state text (lines 17-20):

```swift
// Old:
Text("No apps added yet.")
    .foregroundStyle(.secondary)
    .frame(maxWidth: .infinity, alignment: .center)
    .padding(.vertical, 8)

// New:
VStack(spacing: 4) {
    Text("No apps watched yet")
        .foregroundStyle(.secondary)
    Text("Add one to auto-activate Nocturne when it launches")
        .font(.caption)
        .foregroundStyle(.tertiary)
}
.frame(maxWidth: .infinity, alignment: .center)
.padding(.vertical, 8)
```

- [ ] **Step 2: Polish countdown display**

In `Sources/Nocturne/Views/CountdownView.swift`, update the `updateLabel` method (line 42-45):

```swift
// Old:
private func updateLabel() {
    let elapsed = Date().timeIntervalSince(lastPing)
    let remaining = max(0, Int(Double(interval) - elapsed))
    label.stringValue = "Next ping in: \(remaining)s"
}

// New:
private func updateLabel() {
    let elapsed = Date().timeIntervalSince(lastPing)
    let remaining = max(0, Int(Double(interval) - elapsed))
    label.stringValue = "\u{1F319} Next ping in \(remaining)s"
}
```

- [ ] **Step 3: Verify build**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build 2>&1 | tail -5
```

- [ ] **Step 4: Commit**

```bash
git add Sources/Nocturne/Views/AppsTab.swift Sources/Nocturne/Views/CountdownView.swift
git commit -m "feat: improve empty states and countdown display polish"
```

---

## Phase 4: Documentation & Distribution

### Task 14: ASCII Banner for Build Scripts

**Files:**
- Modify: `scripts/bundle.sh`
- Modify: `scripts/create-dmg.sh`

- [ ] **Step 1: Add banner function to bundle.sh**

In `scripts/bundle.sh`, add the banner function and call it right after the `set -euo pipefail` line (line 2), before the variable declarations:

```bash
# Display Nocturne banner
show_banner() {
    # Warm-to-cool gradient: moon gold → night sky blue
    printf '\033[38;2;242;237;209m ███╗   ██╗ ██████╗  ██████╗████████╗██╗   ██╗██████╗ ███╗   ██╗███████╗\033[0m\n'
    printf '\033[38;2;224;216;186m ████╗  ██║██╔═══██╗██╔════╝╚══██╔══╝██║   ██║██╔══██╗████╗  ██║██╔════╝\033[0m\n'
    printf '\033[38;2;196;188;171m ██╔██╗ ██║██║   ██║██║        ██║   ██║   ██║██████╔╝██╔██╗ ██║█████╗\033[0m\n'
    printf '\033[38;2;154;150;160m ██║╚██╗██║██║   ██║██║        ██║   ██║   ██║██╔══██╗██║╚██╗██║██╔══╝\033[0m\n'
    printf '\033[38;2;112;120;160m ██║ ╚████║╚██████╔╝╚██████╗   ██║   ╚██████╔╝██║  ██║██║ ╚████║███████╗\033[0m\n'
    printf '\033[38;2;74;90;138m ╚═╝  ╚═══╝ ╚═════╝  ╚═════╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝\033[0m\n'
    printf '\033[38;2;74;90;138m              ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;217;209;173m                    🌙 macOS Menu Bar App\033[0m\n'
    printf '\033[38;2;74;90;138m              ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;107;125;176m                      Build System v%s\033[0m\n' "$VERSION"
    echo ""
}
```

Move the `show_banner` call right after `VERSION` is set (after the PlistBuddy line from Task 1):

```bash
VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$PROJECT_DIR/Resources/Info.plist")
show_banner
```

- [ ] **Step 2: Add banner function to create-dmg.sh**

In `scripts/create-dmg.sh`, add the same `show_banner` function after `set -euo pipefail` and call it after `VERSION` is set:

```bash
show_banner() {
    printf '\033[38;2;242;237;209m ███╗   ██╗ ██████╗  ██████╗████████╗██╗   ██╗██████╗ ███╗   ██╗███████╗\033[0m\n'
    printf '\033[38;2;224;216;186m ████╗  ██║██╔═══██╗██╔════╝╚══██╔══╝██║   ██║██╔══██╗████╗  ██║██╔════╝\033[0m\n'
    printf '\033[38;2;196;188;171m ██╔██╗ ██║██║   ██║██║        ██║   ██║   ██║██████╔╝██╔██╗ ██║█████╗\033[0m\n'
    printf '\033[38;2;154;150;160m ██║╚██╗██║██║   ██║██║        ██║   ██║   ██║██╔══██╗██║╚██╗██║██╔══╝\033[0m\n'
    printf '\033[38;2;112;120;160m ██║ ╚████║╚██████╔╝╚██████╗   ██║   ╚██████╔╝██║  ██║██║ ╚████║███████╗\033[0m\n'
    printf '\033[38;2;74;90;138m ╚═╝  ╚═══╝ ╚═════╝  ╚═════╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝\033[0m\n'
    printf '\033[38;2;74;90;138m              ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;217;209;173m                    🌙 macOS Menu Bar App\033[0m\n'
    printf '\033[38;2;74;90;138m              ─────────────────────────────────\033[0m\n'
    printf '\033[38;2;107;125;176m                      Build System v%s\033[0m\n' "$VERSION"
    echo ""
}
```

Call it right after `VERSION` is resolved:

```bash
VERSION="${1:-$PLIST_VERSION}"
show_banner
```

- [ ] **Step 3: Test the banner renders**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && bash -c 'source scripts/bundle.sh' 2>&1 | head -15
```

Verify the ASCII art displays with gradient colors.

- [ ] **Step 4: Commit**

```bash
git add scripts/bundle.sh scripts/create-dmg.sh
git commit -m "feat: add Nocturne ASCII banner with moon gradient to build scripts"
```

---

### Task 15: MIT License

**Files:**
- Create: `LICENSE`

- [ ] **Step 1: Create LICENSE file**

Create `LICENSE` in the repo root:

```
MIT License

Copyright (c) 2026 Pierre-Louis Picard

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

- [ ] **Step 2: Commit**

```bash
git add LICENSE
git commit -m "docs: add MIT license"
```

---

### Task 16: README — Main Repo

**Files:**
- Create: `README.md`

- [ ] **Step 1: Create README.md**

Create `README.md` in the repo root. Use the GitHub username `Pierre-louis242` and repo name `nocturne`:

```markdown
<div align="center">

# 🌙 Nocturne

**A macOS menu bar app that keeps your Mac awake.**

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 5.9](https://img.shields.io/badge/Swift-5.9-F05138?logo=swift&logoColor=white)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Latest Release](https://img.shields.io/github/v/release/Pierre-louis242/nocturne)](https://github.com/Pierre-louis242/nocturne/releases)

</div>

---

Nocturne lives in your menu bar and simulates F15 key presses at a configurable interval, preventing your Mac from going idle or sleeping. It's lightweight, has zero dependencies, and runs as a universal binary on both Intel and Apple Silicon Macs.

## Features

- **Keep-awake** — Simulates F15 key presses to prevent idle/sleep
- **Battery awareness** — Auto-pause on battery power or below a threshold
- **Schedule** — Set active hours and days of the week
- **App watcher** — Auto-activate when specific apps are running
- **Global hotkey** — Toggle Nocturne with a custom keyboard shortcut
- **Analytics** — Track daily usage with a 7-day bar chart and weekly averages
- **Smart overrides** — Manual override always wins, with notification prompts at thresholds

## Installation

### Homebrew (recommended)

```bash
brew tap Pierre-louis242/nocturne_homebrew-tap
brew install --cask nocturne
```

### DMG Download

Download the latest `.dmg` from [GitHub Releases](https://github.com/Pierre-louis242/nocturne/releases), open it, and drag Nocturne to Applications.

### Build from Source

Requires Xcode or Swift toolchain (5.9+).

```bash
git clone https://github.com/Pierre-louis242/nocturne.git
cd nocturne
scripts/bundle.sh
open build/Nocturne.app
```

## Usage

1. **Launch Nocturne** — A moon icon appears in your menu bar
2. **Left-click** the icon to toggle keep-awake on/off (filled moon = active)
3. **Right-click** for the context menu — status, settings, version, quit

### Accessibility Permission

Nocturne requires **Accessibility permission** to simulate key presses. On first launch, macOS will prompt you to grant it:

> System Settings → Privacy & Security → Accessibility → Enable **Nocturne**

### Settings

| Tab | Description |
|-----|-------------|
| **General** | Launch at login, ping interval (10–120 seconds) |
| **Stats** | Current session, today's total, 7-day usage chart |
| **Battery** | Pause on battery power, pause below threshold (5–50%) |
| **Schedule** | Set active hours and days of the week |
| **Apps** | Auto-activate when selected apps are running |
| **Hotkey** | Set a global keyboard shortcut to toggle |

## Requirements

- macOS 13.0 (Ventura) or later
- Accessibility permission (for key simulation and global hotkey)
- Universal binary — runs natively on Intel and Apple Silicon

## Architecture

Nocturne follows a feature-manager pattern with a central coordinator:

- `NocturneState` — Observable shared state with UserDefaults persistence
- `SessionTracker` — Tracks active time with midnight rollover and 14-day history
- `BatteryMonitor` — IOKit power source monitoring
- `ScheduleManager` — Time-based and weekday-based scheduling
- `AppWatcher` — NSWorkspace app lifecycle observation
- `HotkeyManager` — CGEvent tap for global keyboard shortcuts
- `NotificationManager` — Interactive notification prompts for overrides

Zero third-party dependencies. Built entirely with Swift, SwiftUI, AppKit, and system frameworks.

## License

[MIT](LICENSE) — Pierre-Louis Picard
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: add README with features, installation, and usage guide"
```

---

### Task 17: README — Homebrew Tap Repo

**Files:**
- Create README in the Homebrew tap repo (separate repository)

This task requires access to the `nocturne_homebrew-tap` repo. The implementer should clone it, add the README, and push.

- [ ] **Step 1: Clone the tap repo and add README**

```bash
cd /tmp && git clone https://github.com/Pierre-louis242/nocturne_homebrew-tap.git && cd nocturne_homebrew-tap
```

- [ ] **Step 2: Create README.md**

Create `README.md`:

```markdown
# 🌙 Homebrew Tap for Nocturne

This is the official [Homebrew](https://brew.sh) tap for [Nocturne](https://github.com/Pierre-louis242/nocturne), a macOS menu bar app that keeps your Mac awake.

## Installation

```bash
brew tap Pierre-louis242/nocturne_homebrew-tap
brew install --cask nocturne
```

## Updating

```bash
brew upgrade --cask nocturne
```

## More Info

- **Main repository:** [Pierre-louis242/nocturne](https://github.com/Pierre-louis242/nocturne)
- **Releases:** [GitHub Releases](https://github.com/Pierre-louis242/nocturne/releases)
- **License:** [MIT](https://github.com/Pierre-louis242/nocturne/blob/master/LICENSE)
```

- [ ] **Step 3: Add LICENSE**

Create the same `LICENSE` file as in Task 15 (MIT, Pierre-Louis Picard, 2026).

- [ ] **Step 4: Commit and push**

```bash
git add README.md LICENSE
git commit -m "docs: add README and MIT license"
git push origin main
```

- [ ] **Step 5: Clean up**

```bash
rm -rf /tmp/nocturne_homebrew-tap
```

---

### Task 18: Final Verification

**Files:** None (verification only)

- [ ] **Step 1: Run full test suite**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift test 2>&1
```

Expected: All tests pass.

- [ ] **Step 2: Verify build succeeds**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && swift build -c release 2>&1 | tail -5
```

Expected: Build succeeds.

- [ ] **Step 3: Verify version consistency**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && /usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" Resources/Info.plist
```

Expected: `2.1.0`

- [ ] **Step 4: Verify ASCII banner renders**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && head -20 scripts/bundle.sh
```

Verify banner function is present with ANSI color codes.

- [ ] **Step 5: Verify all files present**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && ls -la LICENSE README.md Tests/NocturneTests/
```

Expected: LICENSE, README.md exist; test directory has 4 test files.

- [ ] **Step 6: Review git log**

```bash
cd /Users/Pierre-Louis/Local_Projects/on_duty && git log --oneline -15
```

Verify all commits have clear messages and correct author.
