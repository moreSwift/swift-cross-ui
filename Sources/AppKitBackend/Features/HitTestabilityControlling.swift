@_spi(Backends) import SwiftCrossUI
import AppKit

extension AppKitBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer() -> Widget {
        HitTestabilityContainer()
    }

    public func updateHitTestabilityControlContainer(_ container: NSView, allowsHitTesting: Bool) {
        let container = container as! HitTestabilityContainer
        container.allowsHitTesting = allowsHitTesting
    }
}
