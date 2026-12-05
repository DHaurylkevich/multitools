import SwiftUI

struct InteractiveButtonStyle: ButtonStyle {
    var hoverScale: CGFloat = 1.03
    var pressedScale: CGFloat = 0.94

    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(scale(isPressed: configuration.isPressed))
            .brightness(configuration.isPressed ? -0.04 : (isHovered ? 0.03 : 0))
            .animation(.spring(response: 0.20, dampingFraction: 0.72), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.14), value: isHovered)
            .onHover { isHovered = $0 }
    }

    private func scale(isPressed: Bool) -> CGFloat {
        if isPressed { return pressedScale }
        if isHovered { return hoverScale }
        return 1.0
    }
}
