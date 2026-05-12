import AppKit
import CoreGraphics

/// Live-updating idle counter for the menu bar dropdown. Shows how long the
/// user has been idle versus the configured threshold; resets visibly as the
/// user moves the mouse or types. When idle time exceeds the threshold, the
/// app will nudge on the next internal tick.
final class CountdownView: NSView {
    private let label = NSTextField(labelWithString: "")
    private var timer: Timer?
    private let idleThreshold: Int

    init(idleThreshold: Int) {
        self.idleThreshold = idleThreshold
        super.init(frame: NSRect(x: 0, y: 0, width: 200, height: 22))

        label.font = .menuFont(ofSize: 14)
        label.textColor = .secondaryLabelColor
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(label)

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            label.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        updateLabel()
        let t = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            self?.updateLabel()
        }
        // .common includes event tracking mode, so the timer fires while the menu is open
        RunLoop.current.add(t, forMode: .common)
        timer = t
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
    }

    private func updateLabel() {
        let idle = Int(InputSimulator.secondsSinceLastInput())
        let clamped = min(idle, idleThreshold)
        label.stringValue = "\u{1F319} Idle: \(clamped)s / \(idleThreshold)s"
    }
}
