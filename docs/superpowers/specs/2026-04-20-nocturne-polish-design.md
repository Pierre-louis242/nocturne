# Nocturne Polish Pass — Design Spec

**Date:** 2026-04-20
**Scope:** Code hardening, unit tests, UI polish, documentation, distribution assets
**Goal:** Production-quality release — clean, secure, accessible, well-documented

---

## 1. Code Cleanup & Hardening

### Version Centralization
- Single source of truth in `Info.plist` — set `CFBundleShortVersionString` to `2.1.0`, `CFBundleVersion` to `1`
- `AppDelegate` reads version from `Bundle.main.infoDictionary` instead of hardcoding `"Nocturne v2.0.0"`
- Build scripts (`bundle.sh`, `create-dmg.sh`) read version from Info.plist so DMG filename stays in sync

### Error Handling
- `GeneralTab` — show inline error text when "Launch at Login" registration fails (e.g., "Failed to register — try restarting the app")
- `HotkeyManager` — surface a message when event tap creation fails (usually means Accessibility not granted)
- `BatteryMonitor` — log warning when no power source found (silent is fine here since it's expected on desktops)
- `KeySimulator` — clearer feedback when Accessibility permission is denied

### Error Display Pattern
- Add a lightweight `@Published var lastError: String?` to `NocturneState` that views can display as a temporary inline alert
- Clears after 5 seconds
- No toast library — just a simple conditional `Text` in the relevant tab

### Constants Cleanup
- Battery/schedule check interval (60s) — keep hardcoded, sensible and not user-facing
- Remove magic numbers in MenuBarIcon crater positions — add brief inline comments, not a constants file

---

## 2. Unit Tests

### Strategy
- Add `Tests/NocturneTests/` directory with Swift Testing framework (modern `@Test` macros, not XCTest)
- Focus tests on pure logic — no UI tests, no mocking AppKit
- Extract pure logic into internal functions where currently mixed into timer callbacks (minimal refactoring)

### Test Coverage

| Manager | Tests | Rationale |
|---------|-------|-----------|
| `SessionTracker` | Midnight rollover, duration calculation, history pruning (>14 days after expansion), daily total accumulation | Most complex state logic, date edge cases |
| `ScheduleManager` | Time parsing, weekday matching, "is now in schedule" boundary checks, cross-midnight schedules | String-to-Date conversion edge cases |
| `NocturneState` | UserDefaults round-trip for all property types, dailyHistory JSON encoding/decoding | Persistence correctness |
| `BatteryMonitor` | Threshold logic (pause at/below X%), battery vs plugged-in state transitions | Conditional logic easy to get wrong |
| `KeySimulator` | Permission check return values (not actual key events) | Testable without system permissions |

### Not Tested
- UI views (SwiftUI runtime coupling)
- `HotkeyManager` CGEvent tap (requires Accessibility permission)
- `AppWatcher` NSWorkspace notifications (requires running apps)
- `MenuBarIcon` rendering (visual output)

### Package.swift
- Add test target `NocturneTests` in `Tests/NocturneTests` with dependency on main `Nocturne` target

---

## 3. UI Polish

### Stats Tab — Screen Time Style Redesign
- **Header:** "Weekly Average" label with large `Xh Xm` display (`.title` weight)
- **% change indicator:** Compare current week avg vs previous week — `↑ X%` green or `↓ X%` red
- **Bar chart:** Vertical bars for M-T-W-T-F-S-S with day labels at bottom
- **Dashed average line** crossing horizontally with "avg" label on the right
- **Today's bar:** Solid blue; past days lighter blue (`.opacity(0.5)`)
- **Scale markers:** On the right edge (0, midpoint, max)
- **Single-color bars** (no stacking — only total active time tracked)
- **Data expansion:** Store 14 days of `dailyHistory` instead of 7, to compute previous week for % comparison

### Accessibility Labels
- Weekday buttons: `accessibilityLabel("Monday, active")` / `"Monday, inactive"`
- Hotkey recorder: `accessibilityLabel("Press to record keyboard shortcut")`
- Stat cards: `accessibilityValue("2 hours 15 minutes")`
- Bar chart bars: `accessibilityLabel("Tuesday: 3 hours 20 minutes")`
- Menu bar icon: `accessibilityDescription` on the NSImage

### Empty States
- AppsTab: "No apps watched yet — add one to get started" with subtle moon-themed copy
- StatsTab with no history: "No activity recorded yet — start a session to see your stats"
- Simple text, no illustrations

### Countdown Display
- Replace raw `NSTextField` styling with cleaner typography
- Format: "🌙 Next ping in Xs" or equivalent clean presentation
- Keep lightweight — it's a menu item, not a dashboard

---

## 4. Documentation & Distribution Assets

### MIT License
- Standard MIT text: `Copyright (c) 2026 Pierre-Louis Picard`
- `LICENSE` file in root of both `nocturne` and `nocturne_homebrew-tap` repos

### README — Main Repo (Polished Open-Source Style)
- **Header:** App name + icon + one-line description
- **Badges:** macOS version, license, latest release, Swift version
- **Screenshot placeholder:** Reference for settings window (add actual screenshot later)
- **Features list:** Keep-awake, battery pause, schedule, app watcher, hotkey, analytics
- **Installation:** Three methods — Homebrew cask, DMG from releases, build from source
- **Build from source:** Prerequisites (Xcode/Swift), clone, run `scripts/bundle.sh`
- **Usage:** Menu bar icon, settings walkthrough, Accessibility permission
- **Configuration:** What each tab does
- **Requirements:** macOS version (13+ Ventura), Accessibility permission
- **License:** MIT link

### README — Homebrew Tap Repo
- Minimal format — what the tap is, install command, link to main repo

### ASCII Banner for Build Scripts
- Classic block letters with warm-to-cool gradient (moon gold fading to night sky blue)
- Navy blue separator bars framing subtitle
- Gold "macOS Menu Bar App" text, blue "Build System v2.1" text
- ANSI truecolor escape codes (`\033[38;2;R;G;Bm`)
- Added to top of both `bundle.sh` and `create-dmg.sh`
- Graceful fallback in terminals without truecolor support

**Color palette:**
| Line | Color | Hex |
|------|-------|-----|
| Row 1 | Moon cream | `#F2EDD1` |
| Row 2 | Warm fade | `#E0D8BA` |
| Row 3 | Mid blend | `#C4BCAB` |
| Row 4 | Twilight | `#9A96A0` |
| Row 5 | Night blue | `#7078A0` |
| Row 6 | Deep navy | `#4A5A8A` |
| Separators | Deep navy | `#4A5A8A` |
| Subtitle | Gold | `#D9D1AD` |
| Version | Blue | `#6B7DB0` |

### macOS Compatibility
- Universal binary (Intel + Apple Silicon) — already in place
- Minimum macOS: 13.0 (Ventura) — based on SwiftUI `DatePicker`, `Settings` scene, Swift 5.9
- Document in README requirements section

---

## 5. Author & Licensing

- Git author: Pierre-Louis Picard (`pierrelouis@lucidweb.io`) — already correct
- `Co-Authored-By: Claude` trailers: keep as-is (transparency, industry standard)
- Verify GitHub release author shows correct profile
- MIT license copyright: Pierre-Louis Picard
