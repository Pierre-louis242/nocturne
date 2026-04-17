import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct AppsTab: View {
    @ObservedObject var state: OnDutyState

    var body: some View {
        Form {
            Section {
                Text("Auto-activate On Duty when any of these apps are running.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                if state.watchedApps.isEmpty {
                    Text("No apps added yet.")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                } else {
                    ForEach(state.watchedApps, id: \.self) { bundleID in
                        HStack {
                            appIcon(for: bundleID)
                                .resizable()
                                .frame(width: 20, height: 20)
                            Text(appName(for: bundleID))
                            Spacer()
                            Button(role: .destructive) {
                                removeApp(bundleID)
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            Section {
                Button("Add App...") {
                    pickApp()
                }
            }
        }
        .formStyle(.grouped)
        .padding(.top, 8)
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        if let bundle = Bundle(url: url), let bundleID = bundle.bundleIdentifier {
            if !state.watchedApps.contains(bundleID) {
                state.watchedApps.append(bundleID)
            }
        }
    }

    private func removeApp(_ bundleID: String) {
        state.watchedApps.removeAll { $0 == bundleID }
    }

    private func appName(for bundleID: String) -> String {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            return url.deletingPathExtension().lastPathComponent
        }
        return bundleID
    }

    private func appIcon(for bundleID: String) -> Image {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            let nsImage = NSWorkspace.shared.icon(forFile: url.path)
            return Image(nsImage: nsImage)
        }
        return Image(systemName: "app")
    }
}
