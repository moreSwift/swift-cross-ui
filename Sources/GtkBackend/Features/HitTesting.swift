@_spi(Backends) import SwiftCrossUI
import Gtk

extension GtkBackend: BackendFeatures.HitTesting {
    public func updateHitTestingContainer(_ container: Widget, allowsHitTesting: Bool) {
        container.canTarget = allowsHitTesting
    }
}
