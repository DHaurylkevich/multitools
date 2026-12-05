import SwiftUI

@MainActor
final class RadialController {
    private let onSelectAction: (AppAction) -> Void
    private let menuSettings: MenuSettings
    private let menuState: RadialMenuState
    private var panel: RadialPanel?
    private var visibilityTask: Task<Void, Never>?

    init(
        menuSettings: MenuSettings = MenuSettings(),
        onSelectAction: @escaping (AppAction) -> Void
    ) {
        self.menuSettings = menuSettings
        self.menuState = RadialMenuState(rootItems: menuSettings.rootItems)
        self.onSelectAction = onSelectAction
    }

    @discardableResult
    func toggle() -> Bool {
        if let panel, panel.isVisible, menuState.isPresented {
            close(panel)
            return false
        } else {
            show()
            return true
        }
    }

    func show() {
        visibilityTask?.cancel()
        visibilityTask = nil

        let panel = makePanel()

        menuState.rootItems = menuSettings.rootItems
        menuState.resetToken &+= 1
        menuState.isPresented = false

        positionCenteredOnCursor()

        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)

        visibilityTask = Task { @MainActor [weak self] in
            await Task.yield()
            guard !Task.isCancelled, let self else { return }
            self.menuState.isPresented = true
            self.visibilityTask = nil
        }
    }

    private func close(_ panel: NSPanel, completion: (() -> Void)? = nil) {
        visibilityTask?.cancel()
        menuState.isPresented = false

        visibilityTask = Task { @MainActor [weak self, weak panel] in
            try? await Task.sleep(for: .seconds(RadialMenuTokens.dismissDuration))
            guard !Task.isCancelled, let self, let panel else { return }
            panel.orderOut(nil)
            self.visibilityTask = nil
            completion?()
        }
    }

    private func makePanel() -> RadialPanel {
        if let panel {
            return panel
        }

        let panel = RadialPanel(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: RadialMenuTokens.panelWidth,
                height: RadialMenuTokens.panelHeight
            ),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )

        panel.isFloatingPanel = true
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.onEscape = { [weak self, weak panel] in
            guard let self, let panel else { return }
            self.close(panel)
        }
        panel.contentView = makeContentView(for: panel)

        self.panel = panel
        return panel
    }

    private func makeContentView(for panel: RadialPanel) -> NSView {
        NSHostingView(
            rootView: RadialMenuView(
                state: menuState,
                onClose: { [weak self, weak panel] in
                    guard let self, let panel else { return }
                    self.close(panel)
                },
                onSelectAction: { [weak self, weak panel] action in
                    guard let self, let panel else { return }
                    self.close(panel) {
                        self.onSelectAction(action)
                    }
                }
            )
        )
    }

    private func positionCenteredOnCursor() {
        guard let panel else { return }

        let cursor = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(cursor) } ?? NSScreen.main
        guard let screen else { return }

        let visibleFrame = screen.visibleFrame
        let panelSize = panel.frame.size
        let margin = RadialMenuTokens.screenEdgeMargin

        let ringCenterOffsetFromBottom = (RadialMenuTokens.panelHeight + RadialMenuTokens.labelStripHeight) / 2
        let targetX = cursor.x - (panelSize.width / 2)
        let targetY = cursor.y - ringCenterOffsetFromBottom

        let x = min(max(targetX, visibleFrame.minX + margin), visibleFrame.maxX - panelSize.width - margin)
        let y = min(max(targetY, visibleFrame.minY + margin), visibleFrame.maxY - panelSize.height - margin)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }
}
