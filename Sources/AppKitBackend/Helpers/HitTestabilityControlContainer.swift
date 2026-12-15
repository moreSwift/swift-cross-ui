import AppKit

final class HitTestabilityControlContainer: NSView {
    var allowsHitTesting: Bool = true

    override func hitTest(_ point: NSPoint) -> NSView? {
        if allowsHitTesting {
            return super.hitTest(point)
        } else {
            return nil
        }
    }
}
