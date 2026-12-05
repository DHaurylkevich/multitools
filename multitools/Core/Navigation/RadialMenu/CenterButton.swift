import SwiftUI

struct CenterButton: View {
    let isSubmenuActive: Bool
    let diameter: CGFloat
    let onTap: () -> Void

    @State private var isHovered = false

    private typealias Tokens = RadialMenuTokens
    private typealias Colors = RadialColors

    private var iconName: String {
        isSubmenuActive ? "arrow.uturn.backward" : "xmark"
    }

    private var iconSize: CGFloat {
        isSubmenuActive ? Tokens.backIconSize : Tokens.closeIconSize
    }

    var body: some View {
        Button(action: onTap) {
            ZStack {
                Circle()
                    .fill(isHovered ? Colors.centerHoverFill : Colors.centerButtonFill)
                    .background(.ultraThinMaterial, in: Circle())
                    .frame(width: diameter, height: diameter)
                    .overlay {
                        Circle()
                            .stroke(
                                isHovered ? Colors.centerHoverBorder : Colors.centerBorder,
                                lineWidth: Tokens.centerBorderWidth
                            )
                    }
                    .shadow(
                        color: .black.opacity(isHovered ? 0.16 : 0.10),
                        radius: Tokens.centerShadowRadius,
                        y: 2
                    )

                Image(systemName: iconName)
                    .font(.system(size: iconSize, weight: .bold))
                    .foregroundStyle(isHovered ? .primary : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .buttonStyle(InteractiveButtonStyle(hoverScale: 1.05, pressedScale: 0.90))
        .onHover { hovering in
            withAnimation(Tokens.hoverAnimation) {
                isHovered = hovering
            }
        }
        .contentShape(Circle())
    }
}
