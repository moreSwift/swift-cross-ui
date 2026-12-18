extension BackendFeatures {
    /// Backend methods for handling hit testing.
    ///
    /// Hit testing describes the process a framework goes through to find
    /// the target widget of a pointer or touch interaction.
    ///
    /// Used by:
    /// ``View/allowsHitTesting(_:)``
    @MainActor
    public protocol HitTesting: BackendFeatures.Core {
        /// Creates a container widget taking control over hit testing of its children.
        func createHitTestingContainer(with child: Widget) -> Widget
        /// Updates a container widget taking control over hit testing of its children.
        func updateHitTestingContainer(
            _ container: Widget,
            allowsHitTesting: Bool
        )
    }
}

// Default implementations, wrapping in a normal container
// and warning that it won't work, but doesn't crash.
extension BackendFeatures.HitTesting {
    public func createHitTestingContainer(with child: Widget) -> Widget {
        let container = createContainer()
        insert(child, into: container, at: 0)
        return container
    }

    public func updateHitTestingContainer(
        _ container: Widget,
        allowsHitTesting: Bool
    ) {
        logger.warnOnce("\(Self.self): \(#function) not implemented")
    }
}
