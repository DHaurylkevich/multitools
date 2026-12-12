import SwiftUI

private enum ResultLayout {
    static let headerHorizontalPadding: CGFloat = 12
    static let headerVerticalPadding: CGFloat = 8
    static let contentPadding: CGFloat = 12
    static let maxHeight: CGFloat = 340
}

struct OutputSection: View {
    var title: String = "Result"
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Spacer(minLength: 0)

                CopyButton(text: text, help: "Copy result")
            }
            .padding(.horizontal, ResultLayout.headerHorizontalPadding)
            .padding(.vertical, ResultLayout.headerVerticalPadding)

            Divider()
                .opacity(0.6)

            ViewThatFits(in: .vertical) {
                contentText

                ScrollView {
                    contentText
                }
                .frame(height: ResultLayout.maxHeight)
            }
            .frame(maxHeight: ResultLayout.maxHeight)
        }
        .background(
            RoundedRectangle(cornerRadius: PanelTokens.cardCornerRadius, style: .continuous)
                .fill(PanelTokens.surfaceBackground)
        )
        .overlay {
            RoundedRectangle(cornerRadius: PanelTokens.cardCornerRadius, style: .continuous)
                .strokeBorder(PanelTokens.surfaceBorder, lineWidth: 1)
        }
    }

    private var contentText: some View {
        Text(text)
            .font(.system(size: PanelTokens.bodyFontSize))
            .lineSpacing(3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .textSelection(.enabled)
            .padding(ResultLayout.contentPadding)
    }
}
