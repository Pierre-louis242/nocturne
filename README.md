<div align="center">

```
   ███╗   ██╗ ██████╗  ██████╗████████╗██╗   ██╗██████╗ ███╗   ██╗███████╗    ▄██████▄
   ████╗  ██║██╔═══██╗██╔════╝╚══██╔══╝██║   ██║██╔══██╗████╗  ██║██╔════╝   ██▓████▒██
   ██╔██╗ ██║██║   ██║██║        ██║   ██║   ██║██████╔╝██╔██╗ ██║█████╗     █████▓████
   ██║╚██╗██║██║   ██║██║        ██║   ██║   ██║██╔══██╗██║╚██╗██║██╔══╝     ██▒██░████
   ██║ ╚████║╚██████╔╝╚██████╗   ██║   ╚██████╔╝██║  ██║██║ ╚████║███████╗   ████▒█████
   ╚═╝  ╚═══╝ ╚═════╝  ╚═════╝   ╚═╝    ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═══╝╚══════╝    ▀██████▀
```

**A macOS menu bar app that keeps your Mac awake.**

[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-000000?logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Swift 6.0](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white)](https://swift.org)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Latest Release](https://img.shields.io/github/v/release/Pierre-louis242/nocturne)](https://github.com/Pierre-louis242/nocturne/releases)

</div>

---

Nocturne sits in your menu bar and keeps your Mac looking active to apps like Teams. It watches your input idle time and only nudges the system — via a silent mouse-move event at the current cursor position — once you've been inactive past a configurable threshold. While you're actively using the Mac, it stays completely out of the way. Lightweight, zero dependencies, universal binary for Intel and Apple Silicon.

## Features

- **Idle-aware keep-awake** — Only nudges the system after you've been idle past a configurable threshold; silent while you're actually using the Mac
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

Requires Xcode or Swift toolchain (6.0+).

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

Nocturne requires **Accessibility permission** to read input idle time and post the nudge event. On first launch, macOS will prompt you to grant it:

> System Settings → Privacy & Security → Accessibility → Enable **Nocturne**

### Settings

| Tab | Description |
|-----|-------------|
| **General** | Launch at login, idle threshold (10–120 seconds) |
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
