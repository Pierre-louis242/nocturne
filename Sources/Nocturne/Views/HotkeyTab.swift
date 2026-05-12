import SwiftUI
import AppKit
import Carbon.HIToolbox

private enum HotkeyStatus {
    case listening
    case notConfigured
    case needsAccessibility
}

struct HotkeyTab: View {
    @ObservedObject var state: NocturneState
    @State private var isRecording = false
    @State private var liveModifiers: NSEvent.ModifierFlags = []
    var onHotkeyChanged: (() -> Void)?

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    var body: some View {
        Form {
            Section {
                Text("Set a global keyboard shortcut to toggle Nocturne on and off.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Global Shortcut") {
                statusRow

                HStack {
                    Text("Hotkey")
                    Spacer()

                    if isRecording {
                        let modString = liveModifierString(liveModifiers)
                        let hasModifier = !modString.isEmpty
                        Text(hasModifier ? "\(modString)\u{2026}" : "Hold modifier + key")
                            .foregroundStyle(hasModifier ? .blue : .secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .accessibilityLabel("Recording keyboard shortcut, hold modifier and press key, or press Escape to cancel")
                    } else {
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
                    }
                }
                .background(
                    HotkeyRecorderView(
                        isRecording: $isRecording,
                        liveModifiers: $liveModifiers,
                        keyCode: Binding(
                            get: { state.hotkeyKeyCode },
                            set: { state.hotkeyKeyCode = $0 }
                        ),
                        modifiers: Binding(
                            get: { state.hotkeyModifiers },
                            set: { state.hotkeyModifiers = $0 }
                        ),
                        onRecorded: { onHotkeyChanged?() }
                    )
                    .frame(width: 0, height: 0)
                )

                if state.hotkeyKeyCode != nil {
                    Button("Clear Shortcut") {
                        state.hotkeyKeyCode = nil
                        state.hotkeyModifiers = nil
                        onHotkeyChanged?()
                    }
                }

                if let triggered = state.hotkeyLastTriggered {
                    HStack {
                        Text("Last triggered")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(Self.timeFormatter.string(from: triggered))
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }

                if let error = state.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
    }

    private var status: HotkeyStatus {
        if state.hotkeyKeyCode == nil { return .notConfigured }
        return state.hotkeyIsListening ? .listening : .needsAccessibility
    }

    @ViewBuilder
    private var statusRow: some View {
        HStack(spacing: 6) {
            Image(systemName: "circle.fill")
                .font(.caption2)
                .foregroundStyle(statusColor)
            Text(statusText)
                .foregroundStyle(.secondary)
            Spacer()
            if status == .needsAccessibility {
                Button("Open Accessibility Settings") {
                    openAccessibilitySettings()
                }
                .buttonStyle(.link)
            }
        }
    }

    private var statusText: String {
        switch status {
        case .listening: return "Listening"
        case .notConfigured: return "Not configured"
        case .needsAccessibility: return "Inactive — Accessibility permission needed"
        }
    }

    private var statusColor: Color {
        switch status {
        case .listening: return .green
        case .notConfigured: return .gray
        case .needsAccessibility: return .red
        }
    }

    private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    private var hotkeyDisplayString: String {
        guard let keyCode = state.hotkeyKeyCode else { return "Click to record" }

        var parts: [String] = []
        if let mods = state.hotkeyModifiers {
            let flags = CGEventFlags(rawValue: UInt64(mods))
            if flags.contains(.maskControl) { parts.append("\u{2303}") }
            if flags.contains(.maskAlternate) { parts.append("\u{2325}") }
            if flags.contains(.maskShift) { parts.append("\u{21E7}") }
            if flags.contains(.maskCommand) { parts.append("\u{2318}") }
        }
        parts.append(keyCodeToString(keyCode))
        return parts.joined()
    }

    private func liveModifierString(_ flags: NSEvent.ModifierFlags) -> String {
        var parts: [String] = []
        if flags.contains(.control) { parts.append("\u{2303}") }
        if flags.contains(.option) { parts.append("\u{2325}") }
        if flags.contains(.shift) { parts.append("\u{21E7}") }
        if flags.contains(.command) { parts.append("\u{2318}") }
        return parts.joined()
    }

    private func keyCodeToString(_ keyCode: Int) -> String {
        let keyMap: [Int: String] = [
            kVK_ANSI_A: "A", kVK_ANSI_S: "S", kVK_ANSI_D: "D", kVK_ANSI_F: "F",
            kVK_ANSI_H: "H", kVK_ANSI_G: "G", kVK_ANSI_Z: "Z", kVK_ANSI_X: "X",
            kVK_ANSI_C: "C", kVK_ANSI_V: "V", kVK_ANSI_B: "B", kVK_ANSI_Q: "Q",
            kVK_ANSI_W: "W", kVK_ANSI_E: "E", kVK_ANSI_R: "R", kVK_ANSI_Y: "Y",
            kVK_ANSI_T: "T", kVK_ANSI_1: "1", kVK_ANSI_2: "2", kVK_ANSI_3: "3",
            kVK_ANSI_4: "4", kVK_ANSI_6: "6", kVK_ANSI_5: "5", kVK_ANSI_9: "9",
            kVK_ANSI_7: "7", kVK_ANSI_8: "8", kVK_ANSI_0: "0", kVK_ANSI_O: "O",
            kVK_ANSI_U: "U", kVK_ANSI_I: "I", kVK_ANSI_P: "P", kVK_ANSI_L: "L",
            kVK_ANSI_J: "J", kVK_ANSI_K: "K", kVK_ANSI_N: "N", kVK_ANSI_M: "M",
            kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
            kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8",
            kVK_F9: "F9", kVK_F10: "F10", kVK_F11: "F11", kVK_F12: "F12",
            kVK_Space: "Space", kVK_Return: "Return", kVK_Tab: "Tab",
            kVK_Delete: "Delete", kVK_Escape: "Esc",
        ]
        return keyMap[keyCode] ?? "Key\(keyCode)"
    }
}

/// NSView-based key event recorder that captures the next key combo when `isRecording` is true.
struct HotkeyRecorderView: NSViewRepresentable {
    @Binding var isRecording: Bool
    @Binding var liveModifiers: NSEvent.ModifierFlags
    @Binding var keyCode: Int?
    @Binding var modifiers: Int?
    var onRecorded: () -> Void

    func makeNSView(context: Context) -> RecorderNSView {
        let view = RecorderNSView()
        view.onKeyCombo = { code, mods in
            DispatchQueue.main.async {
                self.keyCode = code
                self.modifiers = mods
                self.isRecording = false
                self.liveModifiers = []
                self.onRecorded()
            }
        }
        view.onModifiersChanged = { mods in
            DispatchQueue.main.async {
                self.liveModifiers = mods
            }
        }
        view.onCancelled = {
            DispatchQueue.main.async {
                self.isRecording = false
                self.liveModifiers = []
            }
        }
        return view
    }

    func updateNSView(_ nsView: RecorderNSView, context: Context) {
        nsView.isRecording = isRecording
        if isRecording {
            nsView.window?.makeFirstResponder(nsView)
        }
    }

    class RecorderNSView: NSView {
        var isRecording = false
        var onKeyCombo: ((Int, Int) -> Void)?
        var onModifiersChanged: ((NSEvent.ModifierFlags) -> Void)?
        var onCancelled: (() -> Void)?

        override var acceptsFirstResponder: Bool { true }

        override func keyDown(with event: NSEvent) {
            guard isRecording else {
                super.keyDown(with: event)
                return
            }

            // Esc cancels recording without modifying state.
            if Int(event.keyCode) == kVK_Escape {
                onCancelled?()
                return
            }

            // Require at least one modifier key
            let relevantModifiers: NSEvent.ModifierFlags = [.command, .control, .option, .shift]
            guard !event.modifierFlags.intersection(relevantModifiers).isEmpty else { return }

            let code = Int(event.keyCode)
            // Convert NSEvent.ModifierFlags to CGEventFlags raw value for HotkeyManager compatibility
            var cgFlags: UInt64 = 0
            let nsFlags = event.modifierFlags
            if nsFlags.contains(.command) { cgFlags |= CGEventFlags.maskCommand.rawValue }
            if nsFlags.contains(.shift) { cgFlags |= CGEventFlags.maskShift.rawValue }
            if nsFlags.contains(.option) { cgFlags |= CGEventFlags.maskAlternate.rawValue }
            if nsFlags.contains(.control) { cgFlags |= CGEventFlags.maskControl.rawValue }
            onKeyCombo?(code, Int(cgFlags))
        }

        override func flagsChanged(with event: NSEvent) {
            guard isRecording else {
                super.flagsChanged(with: event)
                return
            }
            let relevant: NSEvent.ModifierFlags = [.command, .control, .option, .shift]
            onModifiersChanged?(event.modifierFlags.intersection(relevant))
        }
    }
}
