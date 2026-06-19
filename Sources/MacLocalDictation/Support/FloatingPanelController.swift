import AppKit
import Combine
import SwiftUI

@MainActor
final class FloatingPanelController {
    private let panel: FloatingPanel
    private var visibilityCancellable: AnyCancellable?
    private var dragStartOrigin: NSPoint?

    private let positionXKey = "floatingButtonOriginX"
    private let positionYKey = "floatingButtonOriginY"

    init(model: DictationController) {
        panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 78, height: 78),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false

        let view = FloatingButtonView(
            model: model,
            onDragChanged: { [weak self] translation in
                self?.dragPanel(by: translation)
            },
            onDragEnded: { [weak self] in
                self?.finishDragging()
            }
        )
        panel.contentView = NSHostingView(rootView: view)

        restorePosition()

        visibilityCancellable = model.$isOverlayVisible
            .removeDuplicates()
            .sink { [weak self] isVisible in
                guard let self else {
                    return
                }

                if isVisible {
                    self.panel.orderFrontRegardless()
                } else {
                    self.panel.orderOut(nil)
                }
            }
    }

    func savePosition() {
        let origin = panel.frame.origin
        UserDefaults.standard.set(origin.x, forKey: positionXKey)
        UserDefaults.standard.set(origin.y, forKey: positionYKey)
    }

    private func dragPanel(by translation: CGSize) {
        if dragStartOrigin == nil {
            dragStartOrigin = panel.frame.origin
        }

        guard let start = dragStartOrigin else {
            return
        }

        var origin = NSPoint(
            x: start.x + translation.width,
            y: start.y - translation.height
        )

        if let screen = screen(containing: origin) ?? panel.screen ?? NSScreen.main {
            let visible = screen.visibleFrame
            origin.x = min(max(origin.x, visible.minX), visible.maxX - panel.frame.width)
            origin.y = min(max(origin.y, visible.minY), visible.maxY - panel.frame.height)
        }

        panel.setFrameOrigin(origin)
    }

    private func finishDragging() {
        dragStartOrigin = nil
        savePosition()
    }

    private func restorePosition() {
        let defaults = UserDefaults.standard

        if
            defaults.object(forKey: positionXKey) != nil,
            defaults.object(forKey: positionYKey) != nil
        {
            let origin = NSPoint(
                x: defaults.double(forKey: positionXKey),
                y: defaults.double(forKey: positionYKey)
            )

            if let screen = screen(containing: origin) {
                let visible = screen.visibleFrame
                let clamped = NSPoint(
                    x: min(max(origin.x, visible.minX), visible.maxX - panel.frame.width),
                    y: min(max(origin.y, visible.minY), visible.maxY - panel.frame.height)
                )
                panel.setFrameOrigin(clamped)
                return
            }
        }

        guard let visible = NSScreen.main?.visibleFrame else {
            return
        }

        panel.setFrameOrigin(
            NSPoint(
                x: visible.maxX - panel.frame.width - 28,
                y: visible.minY + 92
            )
        )
    }

    private func screen(containing origin: NSPoint) -> NSScreen? {
        NSScreen.screens.first { screen in
            screen.visibleFrame.contains(origin)
        }
    }
}

private final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool {
        false
    }

    override var canBecomeMain: Bool {
        false
    }
}
