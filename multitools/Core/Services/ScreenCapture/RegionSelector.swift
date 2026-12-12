import AppKit
import QuartzCore

private enum RegionOverlayStyle {
    static let dimAlpha: CGFloat = 0.36
    static let borderAlpha: CGFloat = 0.92
    static let borderWidth: CGFloat = 1
    static let cornerBracketLength: CGFloat = 12
    static let cornerBracketWidth: CGFloat = 2.2
    static let minimumSelectionSide: CGFloat = 4
    static let fadeInDuration: TimeInterval = 0.14
}

private enum KeyCode {
    static let escape: UInt16 = 53
}

@MainActor
final class RegionSelector {
    private var windows: [NSWindow] = []
    private var continuation: CheckedContinuation<NSRect?, Never>?

    func selectRegion() async -> NSRect? {
        guard continuation == nil else { return nil }

        return await withCheckedContinuation { continuation in
            self.continuation = continuation
            presentOverlays()
        }
    }

    private func presentOverlays() {
        NSApp.activate(ignoringOtherApps: true)
        NSCursor.crosshair.push()

        for screen in NSScreen.screens {
            let window = SelectionWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.level = .screenSaver
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]

            let view = SelectionView { [weak self] rect in
                self?.finish(with: rect)
            }
            window.contentView = view
            window.alphaValue = 0
            window.makeKeyAndOrderFront(nil)
            window.makeFirstResponder(view)

            NSAnimationContext.runAnimationGroup { context in
                context.duration = RegionOverlayStyle.fadeInDuration
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().alphaValue = 1
            }

            windows.append(window)
        }
    }

    private func finish(with rect: NSRect?) {
        guard let continuation else { return }
        self.continuation = nil

        NSCursor.pop()
        for window in windows {
            window.orderOut(nil)
        }
        windows.removeAll()

        continuation.resume(returning: rect)
    }
}

private final class SelectionWindow: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

private final class SelectionView: NSView {
    private let onFinish: (NSRect?) -> Void
    private var startPoint: NSPoint?
    private var currentPoint: NSPoint?

    private let dimLayer = CAShapeLayer()
    private let borderLayer = CAShapeLayer()
    private let handlesLayer = CAShapeLayer()
    private let badgeLayer = CALayer()
    private let badgeTextLayer = CATextLayer()

    init(onFinish: @escaping (NSRect?) -> Void) {
        self.onFinish = onFinish
        super.init(frame: .zero)
        configureLayers()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    private func configureLayers() {
        wantsLayer = true

        dimLayer.fillRule = .evenOdd
        dimLayer.fillColor = NSColor.black.withAlphaComponent(RegionOverlayStyle.dimAlpha).cgColor

        borderLayer.fillColor = nil
        borderLayer.strokeColor = NSColor.white.withAlphaComponent(RegionOverlayStyle.borderAlpha).cgColor
        borderLayer.lineWidth = RegionOverlayStyle.borderWidth
        borderLayer.isHidden = true

        handlesLayer.fillColor = nil
        handlesLayer.strokeColor = NSColor.controlAccentColor.cgColor
        handlesLayer.lineWidth = RegionOverlayStyle.cornerBracketWidth
        handlesLayer.lineCap = .round
        handlesLayer.lineJoin = .round
        handlesLayer.isHidden = true

        badgeLayer.backgroundColor = NSColor.black.withAlphaComponent(0.78).cgColor
        badgeLayer.cornerRadius = 6
        badgeLayer.borderWidth = 0.75
        badgeLayer.borderColor = NSColor.white.withAlphaComponent(0.18).cgColor
        badgeLayer.isHidden = true

        badgeTextLayer.font = NSFont.monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        badgeTextLayer.fontSize = 11
        badgeTextLayer.foregroundColor = NSColor.white.cgColor
        badgeTextLayer.alignmentMode = .center
        badgeTextLayer.contentsScale = NSScreen.main?.backingScaleFactor ?? 2

        badgeLayer.addSublayer(badgeTextLayer)

        layer?.addSublayer(dimLayer)
        layer?.addSublayer(borderLayer)
        layer?.addSublayer(handlesLayer)
        layer?.addSublayer(badgeLayer)
    }

    override func layout() {
        super.layout()
        dimLayer.frame = bounds
        borderLayer.frame = bounds
        handlesLayer.frame = bounds
        badgeTextLayer.contentsScale = window?.backingScaleFactor ?? 2
        updateSelectionLayers()
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .crosshair)
    }

    override func cancelOperation(_ sender: Any?) {
        onFinish(nil)
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == KeyCode.escape {
            onFinish(nil)
        } else {
            super.keyDown(with: event)
        }
    }

    override func rightMouseDown(with event: NSEvent) {
        onFinish(nil)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        startPoint = point
        currentPoint = point
        updateSelectionLayers()
    }

    override func mouseDragged(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)
        updateSelectionLayers()
    }

    override func mouseUp(with event: NSEvent) {
        currentPoint = convert(event.locationInWindow, from: nil)

        guard let selection,
              selection.width >= RegionOverlayStyle.minimumSelectionSide,
              selection.height >= RegionOverlayStyle.minimumSelectionSide,
              let window else {
            onFinish(nil)
            return
        }

        onFinish(window.convertToScreen(convert(selection, to: nil)))
    }

    private var selection: NSRect? {
        guard let startPoint, let currentPoint else { return nil }

        return NSRect(
            x: min(startPoint.x, currentPoint.x),
            y: min(startPoint.y, currentPoint.y),
            width: abs(currentPoint.x - startPoint.x),
            height: abs(currentPoint.y - startPoint.y)
        )
    }

    private func updateSelectionLayers() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        let dimPath = CGMutablePath()
        dimPath.addRect(bounds)

        if let selection, selection.width > 0, selection.height > 0 {
            dimPath.addRect(selection)
            borderLayer.path = CGPath(rect: selection, transform: nil)
            borderLayer.isHidden = false

            handlesLayer.path = cornerBracketsPath(for: selection)
            handlesLayer.isHidden = false

            updateSizeBadge(for: selection)
        } else {
            borderLayer.path = nil
            borderLayer.isHidden = true
            handlesLayer.path = nil
            handlesLayer.isHidden = true
            badgeLayer.isHidden = true
        }

        dimLayer.path = dimPath
        CATransaction.commit()
    }

    private func cornerBracketsPath(for rect: CGRect) -> CGPath {
        let path = CGMutablePath()
        let len = min(
            RegionOverlayStyle.cornerBracketLength,
            min(rect.width, rect.height) * 0.45
        )
        guard len >= 2 else { return path }

        // Bottom-left
        path.move(to: CGPoint(x: rect.minX, y: rect.minY + len))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + len, y: rect.minY))

        // Bottom-right
        path.move(to: CGPoint(x: rect.maxX - len, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + len))

        // Top-right
        path.move(to: CGPoint(x: rect.maxX, y: rect.maxY - len))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - len, y: rect.maxY))

        // Top-left
        path.move(to: CGPoint(x: rect.minX + len, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY - len))

        return path
    }

    private func updateSizeBadge(for rect: CGRect) {
        let label = "\(Int(rect.width.rounded())) × \(Int(rect.height.rounded()))"
        badgeTextLayer.string = label

        let badgeWidth: CGFloat = max(CGFloat(label.count) * 7.2 + 16, 68)
        let badgeHeight: CGFloat = 22
        let spacing: CGFloat = 8

        var badgeX = rect.maxX - badgeWidth
        badgeX = min(max(badgeX, bounds.minX + 8), bounds.maxX - badgeWidth - 8)

        var badgeY = rect.minY - badgeHeight - spacing
        if badgeY < bounds.minY + 8 {
            badgeY = min(rect.minY + spacing, bounds.maxY - badgeHeight - 8)
        }

        badgeLayer.frame = CGRect(x: badgeX, y: badgeY, width: badgeWidth, height: badgeHeight)
        badgeTextLayer.frame = CGRect(x: 0, y: 3.5, width: badgeWidth, height: 15)
        badgeLayer.isHidden = rect.width < 24 || rect.height < 24
    }
}
