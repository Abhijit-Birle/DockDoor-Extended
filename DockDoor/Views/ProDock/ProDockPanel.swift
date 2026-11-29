import AppKit
import Defaults
import SwiftUI

final class ProDockPanel: NSPanel {
    private var hostingView: NSHostingView<ProDockView>!
    private weak var state: ProDockState?
    private(set) var targetScreen: NSScreen
    private(set) var edge: ProDockEdge
    private(set) var isAutoHidden: Bool = false

    init(state: ProDockState, screen: NSScreen, edge: ProDockEdge) {
        self.state = state
        targetScreen = screen
        self.edge = edge

        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 84),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        level = .statusBar
        isFloatingPanel = true
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        acceptsMouseMovedEvents = true
        isMovable = false

        let rootView = ProDockView(
            state: state,
            screen: screen,
            edge: edge,
            onPreferredSizeChange: { [weak self] _ in
                self?.updateFrame(for: self?.targetScreen ?? screen)
            }
        )
        hostingView = NSHostingView(rootView: rootView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor
        contentView = hostingView

        updateFrame(for: screen)
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func updateConfiguration(screen: NSScreen, edge: ProDockEdge) {
        let needsRootUpdate = self.edge != edge || targetScreen.uniqueIdentifier() != screen.uniqueIdentifier()
        targetScreen = screen
        self.edge = edge

        if needsRootUpdate, let state {
            hostingView.rootView = ProDockView(
                state: state,
                screen: screen,
                edge: edge,
                onPreferredSizeChange: { [weak self] _ in
                    guard let self else { return }
                    updateFrame(for: targetScreen)
                }
            )
        }
        updateFrame(for: screen)
    }

    func setAutoHidden(_ hidden: Bool) {
        guard isAutoHidden != hidden else { return }
        isAutoHidden = hidden
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.22
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            self.animator().alphaValue = hidden ? 0.01 : 1.0
        }
        updateFrame(for: targetScreen, animated: true)
    }

    func updateFrame(for screen: NSScreen, animated: Bool = false) {
        targetScreen = screen
        let fitting = hostingView.fittingSize
        let width = max(80, fitting.width)
        let height = max(68, fitting.height)
        let margin: CGFloat = 8
        let screenFrame = screen.frame

        let origin: CGPoint
        switch edge {
        case .bottom:
            let x = screenFrame.midX - width / 2
            let y = isAutoHidden ? (screenFrame.minY - height + 2) : (screenFrame.minY + margin)
            origin = CGPoint(x: x, y: y)
        case .left:
            let x = isAutoHidden ? (screenFrame.minX - width + 2) : (screenFrame.minX + margin)
            let y = screenFrame.midY - height / 2
            origin = CGPoint(x: x, y: y)
        case .right:
            let x = isAutoHidden ? (screenFrame.maxX - 2) : (screenFrame.maxX - width - margin)
            let y = screenFrame.midY - height / 2
            origin = CGPoint(x: x, y: y)
        }

        let targetRect = NSRect(origin: origin, size: NSSize(width: width, height: height))
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.22
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                self.animator().setFrame(targetRect, display: true)
            }
        } else {
            setFrame(targetRect, display: true)
        }
    }

    func isMouseNearTriggerOrInside(_ mouseLocation: CGPoint) -> Bool {
        if frame.insetBy(dx: -16, dy: -16).contains(mouseLocation) {
            return true
        }

        let screenFrame = targetScreen.frame
        let triggerThickness: CGFloat = 10
        switch edge {
        case .bottom:
            let strip = CGRect(x: screenFrame.minX, y: screenFrame.minY, width: screenFrame.width, height: triggerThickness)
            return strip.contains(mouseLocation)
        case .left:
            let strip = CGRect(x: screenFrame.minX, y: screenFrame.minY, width: triggerThickness, height: screenFrame.height)
            return strip.contains(mouseLocation)
        case .right:
            let strip = CGRect(x: screenFrame.maxX - triggerThickness, y: screenFrame.minY, width: triggerThickness, height: screenFrame.height)
            return strip.contains(mouseLocation)
        }
    }
}
