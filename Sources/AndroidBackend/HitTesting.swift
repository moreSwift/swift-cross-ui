@_spi(Backends) import SwiftCrossUI
import AndroidKit
import SwiftJava

extension AndroidBackend: BackendFeatures.HitTesting {
    public func createHitTestingContainer(with child: Widget) -> Widget {
        return HitTestingContainer(Self.activity, child: child, environment: Self.env)
    }

    public func updateHitTestingContainer(_ container: Widget, allowsHitTesting: Bool) {
        let container = container as! HitTestingContainer
        container.setHitTestabilityEnabled(allowsHitTesting)
    }
}

@JavaClass(
    "dev.swiftcrossui.androidbackend.HitTestingContainer",
    extends: AndroidKit.FrameLayout.self
)
class HitTestingContainer: AndroidKit.FrameLayout {
    @JavaMethod
    @_nonoverride convenience init(
        _ activity: Activity?,
        child: AndroidKit.View?,
        environment: JNIEnvironment? = nil
    )

    @JavaMethod
    func setHitTestabilityEnabled(_ newValue: Bool)
}
