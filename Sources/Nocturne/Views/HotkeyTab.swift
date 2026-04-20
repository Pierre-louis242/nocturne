import SwiftUI
import Carbon.HIToolbox

struct HotkeyTab: View {
    @ObservedObject var state: NocturneState
    @State private var isRecording = false
    var onHotkeyChanged: (() -> Void)?

    var body: some View {
        Form {
            Section {
                Text("Set a global keyboard shortcut to toggle Nocturne on and off.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Global Shortcut") {
                HStack {
                    Text("Hotkey")
                    Spacer()

                    if isRecording {
                        Text("Press a key combo...")
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .accessibilityLabel("Recording keyboard shortcut, press a key combination")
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
            }
        }
        .formStyle(.grouped)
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
                self.onRecorded()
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

        override var acceptsFirstResponder: Bool { true }

        override func keyDown(with event: NSEvent) {
            guard isRecording else {
                super.keyDown(with: event)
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
    }
}
