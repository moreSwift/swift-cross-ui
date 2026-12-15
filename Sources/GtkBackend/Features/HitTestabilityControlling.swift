@_spi(Backends) import SwiftCrossUI
import Gtk

extension GtkBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer() -> Widget {
        createContainer()
    }

    public func updateHitTestabilityControlContainer(_ container: Widget, allowsHitTesting: Bool) {
        container.canTarget = allowsHitTesting
    }
}
