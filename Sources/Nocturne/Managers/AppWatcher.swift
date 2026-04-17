import AppKit

final class AppWatcher {
    private let state: NocturneState
    private var launchObserver: NSObjectProtocol?
    private var terminateObserver: NSObjectProtocol?

    var onShouldActivate: (() -> Void)?
    var onShouldDeactivate: (() -> Void)?

    init(state: NocturneState) {
        self.state = state
    }

    func start() {
        stop()

        let workspace = NSWorkspace.shared
        let center = workspace.notificationCenter

        launchObserver = center.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier,
                  self.state.watchedApps.contains(bundleID) else { return }
            self.onShouldActivate?()
        }

        terminateObserver = center.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self,
                  let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier,
                  self.state.watchedApps.contains(bundleID) else { return }

            // Only deactivate if no other watched apps are still running
            if !self.hasAnyWatchedAppRunning() && !self.state.isManualOverride {
                self.onShouldDeactivate?()
            }
        }

        // Check if any watched app is already running
        if hasAnyWatchedAppRunning() {
            onShouldActivate?()
        }
    }

    func stop() {
        if let obs = launchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
            launchObserver = nil
        }
        if let obs = terminateObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
            terminateObserver = nil
        }
    }

    private func hasAnyWatchedAppRunning() -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        return runningApps.contains { app in
            guard let bundleID = app.bundleIdentifier else { return false }
            return state.watchedApps.contains(bundleID)
        }
    }
}
