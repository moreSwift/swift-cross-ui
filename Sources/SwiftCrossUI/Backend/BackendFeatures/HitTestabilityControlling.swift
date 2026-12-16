extension BackendFeatures {
    @MainActor
    public protocol HitTestabilityControlling: BackendFeatures.Core {
        func createHitTestabilityControlContainer(with child: Widget) -> Widget
        func updateHitTestabilityControlContainer(
            _ container: Widget,
            allowsHitTesting: Bool
        )
    }
}

// Default implementations, wrapping in a normal container
// and warning that it won't work, but doesn't crash.
extension BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer(with child: Widget) -> Widget {
        let container = createContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestabilityControlContainer(
        _ container: Widget,
        allowsHitTesting: Bool
    ) {
        logger
            .warnOnce("\(Self.self): updateHitTestabilityControlContainer(_:, _:) not implemented")
    }
}
