@_spi(Backends) import SwiftCrossUI
import WinUI

extension WinUIBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer() -> Widget {
        createContainer()
    }

    public func updateHitTestabilityControlContainer(_ container: FrameworkElement, allowsHitTesting: Bool) {
        container.isHitTestVisible = allowsHitTesting
    }
}
