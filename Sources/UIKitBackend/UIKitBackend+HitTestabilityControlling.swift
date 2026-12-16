@_spi(Backends) import SwiftCrossUI
import UIKit

extension UIKitBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer(with child: Widget) -> Widget {
        let container = HitTestabilityControlContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestabilityControlContainer(_ container: Widget, allowsHitTesting: Bool) {
        let container = container as! HitTestabilityControlContainer
        container.allowsHitTesting = allowsHitTesting
    }
}

final class HitTestabilityControlContainer: BaseViewWidget {
    var allowsHitTesting: Bool = true

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if allowsHitTesting {
            return super.hitTest(point, with: event)
        } else {
            return nil
        }
    }
}
