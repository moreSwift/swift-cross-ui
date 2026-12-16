@_spi(Backends) import SwiftCrossUI
import AppKit

extension AppKitBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer(with child: Widget) -> Widget {
        let container = HitTestabilityControlContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestabilityControlContainer(_ container: NSView, allowsHitTesting: Bool) {
        let container = container as! HitTestabilityControlContainer
        container.allowsHitTesting = allowsHitTesting
    }
}
