import AppKit
import HotKey
import SwiftUI

struct ShortcutRecorder: View {
    let hotKeyService: HotKeyService?

    @State private var isRecording = false
    @State private var eventMonitor: Any?

    var body: some View {
        HStack(spacing: 8) {
            Button {
                toggleRecording()
            } label: {
                HStack(spacing: 6) {
                    if isRecording {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 7, height: 7)
                        Text("Press shortcut…")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.primary)
                    } else {
                        Text(hotKeyService?.shortcut.displayString ?? HotKeyShortcut.default.displayString)
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundStyle(.primary)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(isRecording ? Color.accentColor.opacity(0.14) : PanelTokens.surfaceBackground)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(
                            isRecording ? Color.accentColor : PanelTokens.surfaceBorder,
                            lineWidth: isRecording ? 1.25 : 1
                        )
                }
            }
            .buttonStyle(InteractiveButtonStyle(hoverScale: 1.02, pressedScale: 0.96))
            .disabled(hotKeyService == nil)

            if isRecording {
                Button("Cancel") {
                    stopRecording()
                }
                .buttonStyle(.borderless)
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        guard let hotKeyService, eventMonitor == nil else { return }
        hotKeyService.setPaused(true)
        isRecording = true

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let modifiers = event.modifierFlags.intersection(HotKeyShortcut.supportedModifiers)

            if event.keyCode == 53 && modifiers.isEmpty {
                stopRecording()
                return nil
            }

            guard !modifiers.isEmpty,
                  let key = Key(carbonKeyCode: UInt32(event.keyCode)) else {
                NSSound.beep()
                return nil
            }

            hotKeyService.update(shortcut: HotKeyShortcut(key: key, modifiers: modifiers))
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
            self.eventMonitor = nil
        }
        if isRecording {
            isRecording = false
            hotKeyService?.setPaused(false)
        }
    }
}
