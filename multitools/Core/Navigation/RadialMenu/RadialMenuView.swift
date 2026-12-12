import Observation
import SwiftUI

@Observable
final class RadialMenuState {
    var rootItems: [RadialMenuItem]
    var isPresented = false
    var resetToken = 0

    init(rootItems: [RadialMenuItem] = RadialMenuBuilder.rootItems) {
        self.rootItems = rootItems
    }
}

struct RadialMenuView: View {
    let state: RadialMenuState
    let onClose: () -> Void
    let onSelectAction: (AppAction) -> Void

    @State private var navigationStack: [[RadialMenuItem]] = []
    @State private var hoveredItemId: String?

    private typealias Tokens = RadialMenuTokens
    private typealias Colors = RadialColors

    private let innerRadiusRatio = Tokens.innerHoleRatio
    private let outerRadius = Tokens.outerRadius

    init(
        state: RadialMenuState = RadialMenuState(),
        onClose: @escaping () -> Void = {},
        onSelectAction: @escaping (AppAction) -> Void
    ) {
        self.state = state
        self.onClose = onClose
        self.onSelectAction = onSelectAction
    }

    private var currentItems: [RadialMenuItem] {
        navigationStack.last ?? state.rootItems
    }

    private var hoveredItem: RadialMenuItem? {
        guard let hoveredItemId else { return nil }
        return currentItems.first { $0.id == hoveredItemId }
    }

    private var isSubmenuActive: Bool {
        !navigationStack.isEmpty
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(.ultraThinMaterial)
                    .overlay {
                        Circle().fill(Colors.ringTint)
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Colors.ringBorderTop, Colors.ringBorderBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: Tokens.ringBorderWidth
                            )
                    }

                segmentsView
                    .id(navigationStack.count)
                    .transition(.asymmetric(
                        insertion: .scale(scale: Tokens.levelEntryScale).combined(with: .opacity),
                        removal: .scale(scale: Tokens.levelExitScale).combined(with: .opacity)
                    ))

                centerButton
            }
            .padding(Tokens.menuPadding)
            .frame(width: Tokens.menuDiameter, height: Tokens.menuDiameter)
            .shadow(
                color: .black.opacity(Tokens.shadowOpacity),
                radius: Tokens.shadowRadius,
                y: Tokens.shadowYOffset
            )

            // Фиксированный слот гарантирует, что кольцо никогда не прыгает при появлении/скрытии подписи.
            Color.clear
                .frame(height: Tokens.labelStripHeight - 10)
                .overlay {
                    hoveredLabelPill
                }
        }
        .scaleEffect(state.isPresented ? 1 : Tokens.appearScale)
        .opacity(state.isPresented ? 1 : 0)
        .animation(Tokens.appearAnimation, value: state.isPresented)
        .animation(Tokens.navigationAnimation, value: navigationStack.count)
        .animation(Tokens.hoverAnimation, value: hoveredItemId)
        .frame(width: Tokens.panelWidth, height: Tokens.panelHeight)
        .onChange(of: state.resetToken) {
            navigationStack.removeAll()
            hoveredItemId = nil
        }
    }

    @ViewBuilder
    private var hoveredLabelPill: some View {
        if let hoveredItem {
            HStack(spacing: 5) {
                Text(hoveredItem.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)

                if case .submenu = hoveredItem.destination {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(.ultraThinMaterial, in: Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
            }
            .shadow(color: .black.opacity(0.14), radius: 6, y: 2)
            .transition(.opacity.combined(with: .scale(scale: 0.90)))
        }
    }

    private var segmentsView: some View {
        ZStack {
            ForEach(Array(currentItems.enumerated()), id: \.element.id) { index, item in
                SegmentView(
                    item: item,
                    index: index,
                    totalCount: currentItems.count,
                    outerRadius: outerRadius,
                    innerRadiusRatio: innerRadiusRatio,
                    isHovered: hoveredItemId == item.id,
                    onTap: {
                        handleTap(for: item)
                    },
                    onHoverChange: { isHovering in
                        if isHovering {
                            hoveredItemId = item.id
                        } else if hoveredItemId == item.id {
                            hoveredItemId = nil
                        }
                    }
                )
            }
        }
    }

    private var centerButton: some View {
        CenterButton(
            isSubmenuActive: isSubmenuActive,
            diameter: Tokens.centerButtonDiameter,
            onTap: handleCenterButtonTap
        )
    }

    private func handleTap(for item: RadialMenuItem) {
        switch item.destination {
        case .submenu(let subItems):
            hoveredItemId = nil
            withAnimation(Tokens.navigationAnimation) {
                navigationStack.append(subItems)
            }
        case .action(let appAction):
            onSelectAction(appAction)
        }
    }

    private func handleCenterButtonTap() {
        if isSubmenuActive {
            hoveredItemId = nil
            withAnimation(Tokens.backAnimation) {
                _ = navigationStack.popLast()
            }
        } else {
            onClose()
        }
    }
}

#Preview("Radial menu") {
    let state = RadialMenuState()
    state.isPresented = true
    return RadialMenuView(
        state: state,
        onSelectAction: { _ in }
    )
}
