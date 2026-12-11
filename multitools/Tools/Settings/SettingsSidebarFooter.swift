import AppKit
import SwiftUI

struct SettingsSidebarFooter: View {
    let shortcutText: String
    let onOpenRadialMenu: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            Button(action: onOpenRadialMenu) {
                HStack {
                    Label("Open Menu", systemImage: "cursorarrow.click.2")
                    Spacer()
                    Text(shortcutText)
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(PanelTokens.hoverFill)
                )
            }
            .buttonStyle(InteractiveButtonStyle(hoverScale: 1.01, pressedScale: 0.97))

            Button(role: .destructive) {
                NSApp.terminate(nil)
            } label: {
                HStack {
                    Label("Quit Multitools", systemImage: "power")
                    Spacer()
                }
                .foregroundStyle(.red)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
            }
            .buttonStyle(InteractiveButtonStyle(hoverScale: 1.01, pressedScale: 0.97))
        }
        .font(.system(size: 12, weight: .medium))
        .padding(10)
    }
}
