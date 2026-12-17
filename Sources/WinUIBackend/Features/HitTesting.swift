@_spi(Backends) import SwiftCrossUI
import WinUI

extension WinUIBackend: BackendFeatures.HitTesting {
    public func updateHitTestingContainer(
        _ container: FrameworkElement,
        allowsHitTesting: Bool
    ) {
        container.isHitTestVisible = allowsHitTesting
    }
}
