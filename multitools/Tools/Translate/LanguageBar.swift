import SwiftUI

struct LanguageBar: View {
    @Binding var language: TranslationLanguage
    @Namespace private var selectionNamespace
    @State private var hoveredLanguage: TranslationLanguage?

    var body: some View {
        HStack(spacing: 10) {
            Text("To")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 3) {
                ForEach(TranslationLanguage.allCases) { item in
                    languagePill(for: item)
                }
            }
            .padding(3)
            .background(
                Capsule()
                    .fill(PanelTokens.surfaceBackground)
            )
            .overlay {
                Capsule()
                    .strokeBorder(PanelTokens.surfaceBorder, lineWidth: 1)
            }

            Spacer(minLength: 0)
        }
    }

    private func languagePill(for item: TranslationLanguage) -> some View {
        let isSelected = language == item
        let isHovered = hoveredLanguage == item

        return Button {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.80)) {
                language = item
            }
        } label: {
            Text(item.title)
                .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? .white : (isHovered ? .primary : .secondary))
                .padding(.horizontal, 11)
                .padding(.vertical, 5)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.accentColor)
                            .matchedGeometryEffect(id: "active-language", in: selectionNamespace)
                            .shadow(color: Color.accentColor.opacity(0.28), radius: 4, y: 1)
                    } else if isHovered {
                        Capsule()
                            .fill(PanelTokens.hoverFill)
                    }
                }
        }
        .buttonStyle(InteractiveButtonStyle(hoverScale: 1.02, pressedScale: 0.95))
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.14)) {
                if hovering {
                    hoveredLanguage = item
                } else if hoveredLanguage == item {
                    hoveredLanguage = nil
                }
            }
        }
    }
}
