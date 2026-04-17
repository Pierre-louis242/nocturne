import AppKit
import Combine
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?

    // Shared state
    let state = OnDutyState()

    // Managers
    private var sessionTracker: SessionTracker!
    private var batteryMonitor: BatteryMonitor!
    private var scheduleManager: ScheduleManager!
    private var appWatcher: AppWatcher!
    private var hotkeyManager: HotkeyManager!
    private var notificationManager: NotificationManager!

    // Ping timer
    private var timer: Timer?
    private var intervalCancellable: AnyCancellable?

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        // Only prompt for accessibility when running as a bundled .app
        if Bundle.main.bundleIdentifier != nil {
            KeySimulator.requestAccessibilityPermission()
        }
        setupManagers()
        observeIntervalChanges()
        activate(manual: false)
    }

    func applicationWillTerminate(_ notification: Notification) {
        deactivate()
        batteryMonitor.stop()
        scheduleManager.stop()
        appWatcher.stop()
        hotkeyManager.stop()
    }

    // MARK: - Manager Setup

    private func setupManagers() {
        notificationManager = NotificationManager(state: state)
        notificationManager.requestPermission()
        notificationManager.onPauseRequested = { [weak self] in
            self?.deactivate()
        }

        sessionTracker = SessionTracker(state: state)

        batteryMonitor = BatteryMonitor(state: state, notificationManager: notificationManager)
        batteryMonitor.onShouldPause = { [weak self] in
            self?.deactivate()
        }
        batteryMonitor.start()

        scheduleManager = ScheduleManager(state: state, notificationManager: notificationManager)
        scheduleManager.onShouldPause = { [weak self] in
            self?.deactivate()
        }
        scheduleManager.onShouldResume = { [weak self] in
            self?.activate(manual: false)
        }
        scheduleManager.start()

        appWatcher = AppWatcher(state: state)
        appWatcher.onShouldActivate = { [weak self] in
            self?.activate(manual: false)
        }
        appWatcher.onShouldDeactivate = { [weak self] in
            self?.deactivate()
        }
        appWatcher.start()

        hotkeyManager = HotkeyManager(state: state)
        hotkeyManager.onToggle = { [weak self] in
            self?.toggle()
        }
        hotkeyManager.start()
    }

    private func observeIntervalChanges() {
        intervalCancellable = state.$pingInterval
            .dropFirst()
            .sink { [weak self] _ in
                guard let self, self.state.isActive else { return }
                self.startTimer()
            }
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        updateIcon()
    }

    private func updateIcon() {
        let symbolName = state.isActive ? "cup.and.saucer.fill" : "cup.and.saucer"
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "On Duty")
            image?.isTemplate = true
            button.image = image
        }
    }

    // MARK: - Click Handling

    @objc private func statusItemClicked() {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            toggle()
        }
    }

    // MARK: - Toggle / Activate / Deactivate

    private func toggle() {
        if state.isActive {
            deactivate()
        } else {
            activate(manual: true)
        }
    }

    private func activate(manual: Bool) {
        guard !state.isActive else { return }
        if manual {
            state.isManualOverride = true
            state.notifiedThisOverride = false
        }
        state.isActive = true
        updateIcon()
        sessionTracker.sessionStarted()
        startTimer()
    }

    private func deactivate() {
        guard state.isActive else { return }
        state.isActive = false
        state.isManualOverride = false
        state.notifiedThisOverride = false
        updateIcon()
        sessionTracker.sessionStopped()
        stopTimer()
    }

    // MARK: - Timer

    private func startTimer() {
        stopTimer()
        ping()
        timer = Timer.scheduledTimer(withTimeInterval: TimeInterval(state.pingInterval), repeats: true) { [weak self] _ in
            self?.ping()
        }
    }

    private func ping() {
        KeySimulator.simulateF15()
        state.lastPing = Date()
        sessionTracker.checkMidnightRollover()
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Context Menu

    private func showMenu() {
        let menu = NSMenu()

        let statusText = state.isActive ? "On Duty: Active" : "On Duty: Inactive"
        let statusMenuItem = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        if let lastPing = state.lastPing {
            let timeStr = Self.timeFormatter.string(from: lastPing)
            let pingItem = NSMenuItem(title: "Last ping: \(timeStr)", action: nil, keyEquivalent: "")
            pingItem.isEnabled = false
            menu.addItem(pingItem)

            if state.isActive {
                let elapsed = Date().timeIntervalSince(lastPing)
                let remaining = max(0, Int(Double(state.pingInterval) - elapsed))
                let nextItem = NSMenuItem(title: "Next ping in: \(remaining)s", action: nil, keyEquivalent: "")
                nextItem.isEnabled = false
                menu.addItem(nextItem)
            }
        }

        if Bundle.main.bundleIdentifier != nil && !KeySimulator.hasAccessibilityPermission {
            let permItem = NSMenuItem(title: "Accessibility permission required", action: nil, keyEquivalent: "")
            permItem.isEnabled = false
            menu.addItem(permItem)
        }

        menu.addItem(.separator())

        let versionItem = NSMenuItem(title: "On Duty v2.0.0", action: nil, keyEquivalent: "")
        versionItem.isEnabled = false
        versionItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: "Version")
        menu.addItem(versionItem)

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings")
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit On Duty", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        quitItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: "Quit")
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        DispatchQueue.main.async {
            self.statusItem.menu = nil
        }
    }

    // MARK: - Actions

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView(state: state, onHotkeyChanged: { [weak self] in
                self?.hotkeyManager.restart()
            })
            let hostingController = NSHostingController(rootView: view)
            let window = NSWindow(contentViewController: hostingController)
            window.title = "On Duty Settings"
            window.styleMask = [.titled, .closable, .fullSizeContentView]
            window.titlebarAppearsTransparent = true
            window.titlebarSeparatorStyle = .none
            window.titleVisibility = .visible
            window.setContentSize(NSSize(width: 420, height: 340))
            window.center()
            settingsWindow = window
        }
        // Delay activation so the menu fully dismisses first
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            self.settingsWindow?.makeKeyAndOrderFront(nil)
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
