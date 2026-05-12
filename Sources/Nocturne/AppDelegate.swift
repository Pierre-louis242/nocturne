import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var settingsWindow: NSWindow?

    // Shared state
    let state = NocturneState()

    // Managers
    private var sessionTracker: SessionTracker!
    private var batteryMonitor: BatteryMonitor!
    private var scheduleManager: ScheduleManager!
    private var appWatcher: AppWatcher!
    private var hotkeyManager: HotkeyManager!
    private var notificationManager: NotificationManager!

    // Tick timer — fixed internal cadence; idle gating decides when to nudge
    private var timer: Timer?
    private var didBecomeActiveObserver: NSObjectProtocol?

    /// How often we wake up to check input idle time. Hardcoded; not user-facing.
    private static let tickInterval: TimeInterval = 5

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        InputSimulator.requestAccessibilityPermission()
        setupManagers()
        observeAppActivation()
        activate(manual: false)
    }

    func applicationWillTerminate(_ notification: Notification) {
        deactivate()
        batteryMonitor.stop()
        scheduleManager.stop()
        appWatcher.stop()
        hotkeyManager.stop()
        if let observer = didBecomeActiveObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    /// When the user returns to Nocturne — typically after granting Accessibility
    /// permission in System Settings — try to install the hotkey tap again if it
    /// failed previously. No-op when the tap is already active.
    private func observeAppActivation() {
        didBecomeActiveObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            if self.state.hotkeyKeyCode != nil && !self.state.hotkeyIsListening {
                self.hotkeyManager.restart()
            }
        }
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
        if let button = statusItem.button {
            button.image = MenuBarIcon.moon(filled: state.isActive)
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
        tick()
        timer = Timer.scheduledTimer(withTimeInterval: Self.tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    /// Wake up, check idle time, and nudge only if the user has been inactive
    /// for at least `state.idleThreshold` seconds. Otherwise no-op — the user is
    /// already keeping the system alive, so Teams sees them as active naturally.
    private func tick() {
        sessionTracker.checkMidnightRollover()
        if InputSimulator.secondsSinceLastInput() >= TimeInterval(state.idleThreshold) {
            InputSimulator.nudge()
            state.lastNudge = Date()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Context Menu

    private func showMenu() {
        let menu = NSMenu()

        let statusText = state.isActive ? "Nocturne: Active" : "Nocturne: Inactive"
        let statusMenuItem = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        if let lastNudge = state.lastNudge {
            let timeStr = Self.timeFormatter.string(from: lastNudge)
            let nudgeItem = NSMenuItem(title: "Last nudge: \(timeStr)", action: nil, keyEquivalent: "")
            nudgeItem.isEnabled = false
            menu.addItem(nudgeItem)
        }

        if state.isActive {
            let idleItem = NSMenuItem()
            idleItem.view = CountdownView(idleThreshold: state.idleThreshold)
            menu.addItem(idleItem)
        }

        menu.addItem(.separator())

        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let versionItem = NSMenuItem(title: "Nocturne v\(version)", action: nil, keyEquivalent: "")
        versionItem.isEnabled = false
        versionItem.image = NSImage(systemSymbolName: "info.circle", accessibilityDescription: "Version")
        menu.addItem(versionItem)

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        settingsItem.image = NSImage(systemSymbolName: "gearshape", accessibilityDescription: "Settings")
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit Nocturne", action: #selector(quit), keyEquivalent: "q")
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
            window.title = "Nocturne Settings"
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 420, height: 340))
            window.center()
            settingsWindow = window
        }
        // For menu bar apps: bring window to front reliably
        NSApp.setActivationPolicy(.accessory)
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
