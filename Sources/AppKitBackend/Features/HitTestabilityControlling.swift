@_spi(Backends) import SwiftCrossUI
import AppKit

extension AppKitBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer() -> Widget {
        HitTestabilityControlContainer()
    }

    public func updateHitTestabilityControlContainer(_ container: NSView, allowsHitTesting: Bool) {
        let container = container as! HitTestabilityControlContainer
        container.allowsHitTesting = allowsHitTesting
    }
}
