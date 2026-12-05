import SwiftUI

private enum InputBarLayout {
    static let horizontalSpacing: CGFloat = 10
    static let verticalTextPadding: CGFloat = 4
    static let innerPadding: CGFloat = 12

    static let buttonSize: CGFloat = 28
    static let iconSize: CGFloat = 12
    static let stopIconSize: CGFloat = 10
    static let iconScaleTransition: CGFloat = 0.7
    static let submitIcon = "arrow.up"
    static let stopIcon = "stop.fill"

    static let approximateLineHeight: CGFloat = 20
    static let minLines = 2
    static let maxLines = 10

    static let stateAnimation: Animation = .spring(response: 0.22, dampingFraction: 0.78)
    static let swapTransition: AnyTransition =
        .opacity.combined(with: .scale(scale: iconScaleTransition))
}

struct TextInputSection: View {
    @Binding var text: String

    let placeholder: String
    let isLoading: Bool
    var submitHelp: String = "Submit (Enter)"
    var onCancel: (() -> Void)? = nil
    let onSubmit: () -> Void

    @FocusState private var isFocused: Bool

    @State private var fieldHeight: CGFloat = 0

    private var canSubmit: Bool {
        !isLoading && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var canCancel: Bool {
        isLoading && onCancel != nil
    }

    private var visibleHeight: CGFloat {
        let minimum = CGFloat(InputBarLayout.minLines) * InputBarLayout.approximateLineHeight
        let maximum = CGFloat(InputBarLayout.maxLines) * InputBarLayout.approximateLineHeight
        return min(max(fieldHeight, minimum), maximum)
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: InputBarLayout.horizontalSpacing) {
            ScrollView(.vertical) {
                TextField(placeholder, text: $text, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: PanelTokens.bodyFontSize))
                    .padding(.vertical, InputBarLayout.verticalTextPadding)
                    .focused($isFocused)
                    .onKeyPress(keys: [.return]) { press in
                        guard !press.modifiers.contains(.shift) else { return .ignored }
                        handleSubmit()
                        return .handled
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .background(
                        GeometryReader { proxy in
                            Color.clear.preference(
                                key: InputFieldHeightKey.self,
                                value: proxy.size.height
                            )
                        }
                    )
            }
            .frame(height: visibleHeight)
            .scrollDisabled(fieldHeight <= visibleHeight)
            .onPreferenceChange(InputFieldHeightKey.self) { height in
                fieldHeight = height
            }

            actionButton
        }
        .padding(InputBarLayout.innerPadding)
        .background(
            RoundedRectangle(cornerRadius: PanelTokens.cardCornerRadius, style: .continuous)
                .fill(PanelTokens.surfaceBackground)
        )
        .overlay {
            RoundedRectangle(cornerRadius: PanelTokens.cardCornerRadius, style: .continuous)
                .strokeBorder(
                    isFocused ? PanelTokens.focusedBorder : PanelTokens.surfaceBorder,
                    lineWidth: isFocused ? 1.25 : 1
                )
        }
        .shadow(color: .black.opacity(isFocused ? 0.08 : 0.03), radius: isFocused ? 8 : 3, y: 2)
        .animation(.easeOut(duration: 0.16), value: isFocused)
        .task {
            isFocused = true
        }
    }

    private var actionButton: some View {
        Button(action: handleActionButtonTap) {
            ZStack {
                if canCancel {
                    Image(systemName: InputBarLayout.stopIcon)
                        .font(.system(size: InputBarLayout.stopIconSize, weight: .bold))
                        .foregroundStyle(.primary)
                        .transition(InputBarLayout.swapTransition)
                } else if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .transition(InputBarLayout.swapTransition)
                } else {
                    Image(systemName: InputBarLayout.submitIcon)
                        .font(.system(size: InputBarLayout.iconSize, weight: .bold))
                        .foregroundStyle(canSubmit ? .white : .secondary)
                        .transition(InputBarLayout.swapTransition)
                }
            }
            .frame(width: InputBarLayout.buttonSize, height: InputBarLayout.buttonSize)
            .background(
                Circle().fill(
                    canSubmit ? Color.accentColor : Color.primary.opacity(canCancel ? 0.14 : 0.08)
                )
            )
            .shadow(
                color: canSubmit ? Color.accentColor.opacity(0.30) : .clear,
                radius: 5,
                y: 2
            )
            .animation(InputBarLayout.stateAnimation, value: isLoading)
            .animation(InputBarLayout.stateAnimation, value: canSubmit)
        }
        .buttonStyle(InteractiveButtonStyle(hoverScale: 1.07, pressedScale: 0.90))
        .disabled(!canSubmit && !canCancel)
        .keyboardShortcut(.return, modifiers: .command)
        .help(canCancel ? "Stop generation" : submitHelp)
    }

    private func handleActionButtonTap() {
        if canCancel {
            onCancel?()
        } else {
            handleSubmit()
        }
    }

    private func handleSubmit() {
        guard canSubmit else { return }
        onSubmit()
    }
}

private struct InputFieldHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}
