import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private var isActive = false
    private var eventMonitor: Any?
    private var settingsWindow: NSWindow?

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupStatusItem()
        setupEventMonitor()
        KeySimulator.requestAccessibilityPermission()
        activate()
    }

    func applicationWillTerminate(_ notification: Notification) {
        deactivate()
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        updateIcon()
    }

    private func updateIcon() {
        let symbolName = isActive ? "cup.and.saucer.fill" : "cup.and.saucer"
        if let button = statusItem.button {
            let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "On Duty")
            image?.isTemplate = true
            button.image = image
        }
    }

    // MARK: - Event Monitor (Left-click vs Right-click)

    private func setupEventMonitor() {
        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseUp, .rightMouseUp]) { [weak self] event in
            guard let self,
                  let button = self.statusItem.button,
                  event.window == button.window else {
                return event
            }

            if event.type == .leftMouseUp {
                self.toggle()
                return nil // consume the event
            } else if event.type == .rightMouseUp {
                self.showMenu()
                return nil
            }

            return event
        }
    }

    // MARK: - Toggle

    private func toggle() {
        if isActive {
            deactivate()
        } else {
            activate()
        }
    }

    private func activate() {
        isActive = true
        updateIcon()
        startTimer()
    }

    private func deactivate() {
        isActive = false
        updateIcon()
        stopTimer()
    }

    // MARK: - Timer

    private func startTimer() {
        stopTimer()
        // Fire immediately, then every 59 seconds
        KeySimulator.simulateF15()
        timer = Timer.scheduledTimer(withTimeInterval: 59, repeats: true) { _ in
            KeySimulator.simulateF15()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - Context Menu

    private func showMenu() {
        let menu = NSMenu()

        let statusText = isActive ? "On Duty: Active" : "On Duty: Inactive"
        let statusMenuItem = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        statusMenuItem.isEnabled = false
        menu.addItem(statusMenuItem)

        if !KeySimulator.hasAccessibilityPermission {
            let permItem = NSMenuItem(title: "Accessibility permission required", action: nil, keyEquivalent: "")
            permItem.isEnabled = false
            menu.addItem(permItem)
        }

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let quitItem = NSMenuItem(title: "Quit On Duty", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        // Clear menu so left-click doesn't trigger it next time
        DispatchQueue.main.async {
            self.statusItem.menu = nil
        }
    }

    // MARK: - Actions

    @objc private func openSettings() {
        if settingsWindow == nil {
            let view = SettingsView()
            let hostingController = NSHostingController(rootView: view)
            let window = NSWindow(contentViewController: hostingController)
            window.title = "On Duty Settings"
            window.styleMask = [.titled, .closable]
            window.setContentSize(NSSize(width: 280, height: 120))
            window.center()
            settingsWindow = window
        }
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
