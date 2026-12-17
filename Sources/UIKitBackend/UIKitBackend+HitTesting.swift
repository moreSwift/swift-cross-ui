@_spi(Backends) import SwiftCrossUI
import UIKit

extension UIKitBackend: BackendFeatures.HitTesting {
    public func createHitTestingContainer(with child: Widget) -> Widget {
        let container = HitTestingContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestingContainer(_ container: Widget, allowsHitTesting: Bool) {
        let container = container as! HitTestingContainer
        container.allowsHitTesting = allowsHitTesting
    }
}

final class HitTestingContainer: BaseViewWidget {
    var allowsHitTesting: Bool = true

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        if allowsHitTesting {
            return super.hitTest(point, with: event)
        } else {
            return nil
        }
    }
}
