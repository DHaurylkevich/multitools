import AppKit
import QuartzCore
import SwiftUI

private enum WindowTransitionTokens {
    static let presentDuration: TimeInterval = 0.18
    static let contentSwapDuration: TimeInterval = 0.16
    static let slideOffset: CGFloat = 10
    static let minSize = NSSize(width: 420, height: 280)
}

@MainActor
final class WindowCoordinator {
    private var windows: [String: NSWindow] = [:]
    private var closeObservers: [String: NSObjectProtocol] = [:]

    func present(_ toolWindow: ToolWindow, content: AnyView) {
        if let existing = windows[toolWindow.id] {
            if toolWindow.replaceExistingContent {
                replaceContent(of: existing, with: content)
            }
            reveal(existing)
            return
        }

        let window = makeWindow(toolWindow, content: content)
        windows[toolWindow.id] = window
        observeClose(of: window, id: toolWindow.id)

        presentAnimated(window)
    }

    private func makeWindow(_ toolWindow: ToolWindow, content: AnyView) -> NSWindow {
        let window = NSWindow(
            contentViewController: NSHostingController(rootView: content)
        )
        window.title = toolWindow.title
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false
        window.minSize = WindowTransitionTokens.minSize
        window.setContentSize(toolWindow.size)
        window.center()
        return window
    }

    private func replaceContent(of window: NSWindow, with content: AnyView) {
        let transition = CATransition()
        transition.type = .fade
        transition.duration = WindowTransitionTokens.contentSwapDuration
        transition.timingFunction = CAMediaTimingFunction(name: .easeOut)
        window.contentView?.wantsLayer = true
        window.contentView?.layer?.add(transition, forKey: "contentSwap")

        if let hosting = window.contentViewController as? NSHostingController<AnyView> {
            hosting.rootView = content
        } else {
            window.contentViewController = NSHostingController(rootView: content)
        }
    }

    private func presentAnimated(_ window: NSWindow) {
        let targetFrame = window.frame
        var startFrame = targetFrame
        startFrame.origin.y -= WindowTransitionTokens.slideOffset

        window.setFrame(startFrame, display: false)
        window.alphaValue = 0

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        NSAnimationContext.runAnimationGroup { context in
            context.duration = WindowTransitionTokens.presentDuration
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            window.animator().alphaValue = 1
            window.animator().setFrame(targetFrame, display: true)
        }
    }

    private func reveal(_ window: NSWindow) {
        if window.isMiniaturized {
            window.deminiaturize(nil)
        }

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)

        if window.alphaValue < 1 {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = WindowTransitionTokens.presentDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().alphaValue = 1
            }
        }
    }

    private func observeClose(of window: NSWindow, id: String) {
        closeObservers[id] = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: window,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.forget(id)
            }
        }
    }

    private func forget(_ id: String) {
        if let observer = closeObservers.removeValue(forKey: id) {
            NotificationCenter.default.removeObserver(observer)
        }
        windows.removeValue(forKey: id)
    }
}
