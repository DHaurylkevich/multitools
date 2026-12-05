import SwiftUI

enum PanelTokens {
    static let minWidth: CGFloat = 420

    static let contentPadding: CGFloat = 16
    static let sectionSpacing: CGFloat = 12
    static let topPadding: CGFloat = 8
    static let errorBottomPadding: CGFloat = 12

    static let cardCornerRadius: CGFloat = 12
    static let bodyFontSize: CGFloat = 14

    static let surfaceBackground = Color(nsColor: .controlBackgroundColor).opacity(0.65)
    static let surfaceBorder = Color.primary.opacity(0.09)
    static let focusedBorder = Color.accentColor.opacity(0.65)
    static let hoverFill = Color.primary.opacity(0.06)
}
