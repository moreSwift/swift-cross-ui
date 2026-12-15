extension BackendFeatures {
    @MainActor
    public protocol HitTestabilityControlling: BackendFeatures.Core {
        func createHitTestabilityControlContainer() -> Widget
        func updateHitTestabilityControlContainer(
            _ container: Widget,
            allowsHitTesting: Bool
        )
    }
}
