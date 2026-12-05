import SwiftUI

enum RadialMenuTokens {
    static let outerRadius: CGFloat = 104
    static let innerHoleRatio: CGFloat = 0.37

    static let scaleEffectSegment: CGFloat = 1.045
    static let pressedScaleSegment: CGFloat = 0.95

    static let menuDiameter: CGFloat = (outerRadius * 2) * scaleEffectSegment
    static let centerButtonDiameter: CGFloat = outerRadius * innerHoleRatio * 2

    static let shadowMargin: CGFloat = 28
    static let labelStripHeight: CGFloat = 38

    static let panelWidth: CGFloat = menuDiameter + shadowMargin * 2
    static let panelHeight: CGFloat = menuDiameter + shadowMargin * 2 + labelStripHeight

    static let segmentGapAngle: Angle = .degrees(2.2)
    static let screenEdgeMargin: CGFloat = 10

    static let iconSize: CGFloat = 20
    static let iconHoverScale: CGFloat = 1.12

    static let levelEntryScale: CGFloat = 0.84
    static let levelExitScale: CGFloat = 0.22

    static let hoverAnimation: Animation = .spring(response: 0.22, dampingFraction: 0.76)
    static let pressAnimation: Animation = .spring(response: 0.16, dampingFraction: 0.72)
    static let navigationAnimation: Animation = .spring(response: 0.28, dampingFraction: 0.80)
    static let backAnimation: Animation = .spring(response: 0.30, dampingFraction: 0.82)
    static let appearAnimation: Animation = .spring(response: 0.24, dampingFraction: 0.78)
    static let dismissDuration: TimeInterval = 0.12

    static let appearScale: CGFloat = 0.88

    static let centerBorderWidth: CGFloat = 1
    static let centerShadowRadius: CGFloat = 6

    static let backIconSize: CGFloat = 13
    static let closeIconSize: CGFloat = 11

    static let menuPadding: CGFloat = 5
    static let ringBorderWidth: CGFloat = 1
    static let segmentBorderWidth: CGFloat = 0.8
    static let segmentHoverBorderWidth: CGFloat = 1.25

    static let shadowOpacity: Double = 0.24
    static let shadowRadius: CGFloat = 18
    static let shadowYOffset: CGFloat = 6
}

enum RadialColors {
    static let ringTint = Color(nsColor: .windowBackgroundColor).opacity(0.32)
    static let ringBorderTop = Color.white.opacity(0.45)
    static let ringBorderBottom = Color.primary.opacity(0.12)

    static let segmentTop = Color.primary.opacity(0.06)
    static let segmentBottom = Color.primary.opacity(0.025)
    static let segmentBorder = Color.primary.opacity(0.10)

    static let segmentHoverTop = Color.accentColor.opacity(0.28)
    static let segmentHoverBottom = Color.accentColor.opacity(0.14)
    static let segmentHoverBorder = Color.accentColor.opacity(0.65)

    static let iconDefault = Color.primary.opacity(0.84)
    static let iconHover = Color.primary

    static let centerButtonFill = Color(nsColor: .controlBackgroundColor).opacity(0.92)
    static let centerHoverFill = Color.accentColor.opacity(0.14)
    static let centerBorder = Color.primary.opacity(0.14)
    static let centerHoverBorder = Color.accentColor.opacity(0.48)
}
