import SwiftUI
import AppKit

/// Reliable hover tracking for non-activating / background panels.
/// SwiftUI's `onHover` can miss events when the app is not active, so we
/// install an NSTrackingArea with `.activeAlways` instead.
struct HoverTrackingView: NSViewRepresentable {
    var onHoverChange: (Bool) -> Void

    func makeNSView(context: Context) -> HoverView {
        let view = HoverView()
        view.onHoverChange = onHoverChange
        return view
    }

    func updateNSView(_ nsView: HoverView, context: Context) {
        nsView.onHoverChange = onHoverChange
    }

    final class HoverView: NSView {
        var onHoverChange: ((Bool) -> Void)?
        private var trackingArea: NSTrackingArea?

        override func updateTrackingAreas() {
            super.updateTrackingAreas()

            if let trackingArea {
                removeTrackingArea(trackingArea)
            }

            let area = NSTrackingArea(
                rect: bounds,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
            addTrackingArea(area)
            trackingArea = area
        }

        override func mouseEntered(with event: NSEvent) {
            onHoverChange?(true)
        }

        override func mouseExited(with event: NSEvent) {
            onHoverChange?(false)
        }

        // Never intercept clicks; this view exists only for hover tracking.
        override func hitTest(_ point: NSPoint) -> NSView? {
            nil
        }
    }
}
