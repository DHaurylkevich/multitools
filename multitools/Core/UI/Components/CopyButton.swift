import SwiftUI

struct CopyButton: View {
    let text: String
    var help: String = "Copy"

    @State private var isCopied = false
    @State private var isHovered = false
    @State private var resetTask: Task<Void, Never>?

    private enum Layout {
        static let iconSize: CGFloat = 12
        static let buttonSize: CGFloat = 26
        static let copyIcon = "doc.on.doc"
        static let copiedIcon = "checkmark"
        static let feedbackAnimation: Animation = .spring(response: 0.24, dampingFraction: 0.78)
    }

    var body: some View {
        Button(action: copy) {
            Image(systemName: isCopied ? Layout.copiedIcon : Layout.copyIcon)
                .font(.system(size: Layout.iconSize, weight: .semibold))
                .foregroundStyle(isCopied ? .green : (isHovered ? .primary : .secondary))
                .frame(width: Layout.buttonSize, height: Layout.buttonSize)
                .background(
                    Circle().fill(
                        isCopied
                            ? Color.green.opacity(0.14)
                            : (isHovered ? PanelTokens.hoverFill : .clear)
                    )
                )
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(InteractiveButtonStyle(hoverScale: 1.06, pressedScale: 0.90))
        .onHover { isHovered = $0 }
        .help(isCopied ? "Copied!" : help)
        .animation(Layout.feedbackAnimation, value: isCopied)
        .animation(.easeOut(duration: 0.14), value: isHovered)
    }

    private func copy() {
        Clipboard.copy(text)
        isCopied = true

        resetTask?.cancel()
        resetTask = Task {
            try? await Task.sleep(for: FeedbackTokens.copyConfirmation)
            guard !Task.isCancelled else { return }
            isCopied = false
        }
    }
}
