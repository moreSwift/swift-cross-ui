@_spi(Backends) import SwiftCrossUI
import AppKit

extension AppKitBackend: BackendFeatures.HitTesting {
    public func createHitTestingContainer(with child: Widget) -> Widget {
        let container = HitTestingContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestingContainer(_ container: NSView, allowsHitTesting: Bool) {
        let container = container as! HitTestingContainer
        container.allowsHitTesting = allowsHitTesting
    }
}
