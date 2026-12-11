import SwiftUI

struct GeneralSettingsView: View {
    let hotKeyService: HotKeyService?

    var body: some View {
        Form {
            Section("Global shortcut") {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Toggle Radial Menu")
                        Text("Press anywhere on macOS to open the menu under your cursor.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    ShortcutRecorder(hotKeyService: hotKeyService)
                }

                if let hotKeyService, hotKeyService.shortcut != .default {
                    HStack {
                        Spacer()
                        Button("Reset to \(HotKeyShortcut.default.displayString)") {
                            hotKeyService.resetToDefault()
                        }
                    }
                }
            }

            Section("Tips") {
                Label("Press Esc while the radial menu or screenshot overlay is open to cancel.", systemImage: "escape")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Label("Hold Shift + Enter inside any input box to insert a new line.", systemImage: "return")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
