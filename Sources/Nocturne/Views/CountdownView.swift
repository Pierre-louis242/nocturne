import AppKit

/// A live-updating countdown label for use as an NSMenuItem view.
final class CountdownView: NSView {
    private let label = NSTextField(labelWithString: "")
    private var timer: Timer?
    private let lastPing: Date
    private let interval: Int

    init(lastPing: Date, interval: Int) {
        self.lastPing = lastPing
        self.interval = interval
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
        let elapsed = Date().timeIntervalSince(lastPing)
        let remaining = max(0, Int(Double(interval) - elapsed))
        label.stringValue = "\u{1F319} Next ping in \(remaining)s"
    }
}
