@_spi(Backends) import SwiftCrossUI
import AndroidKit
import SwiftJava

extension AndroidBackend: BackendFeatures.HitTestabilityControlling {
    public func createHitTestabilityControlContainer(with child: Widget) -> Widget {
        return HitTestabilityControlContainer(Self.activity, child: child, environment: Self.env)
    }

    public func updateHitTestabilityControlContainer(_ container: Widget, allowsHitTesting: Bool) {
        let container = container as! HitTestabilityControlContainer
        container.setHitTestabilityEnabled(allowsHitTesting)
    }
}

@JavaClass(
    "dev.swiftcrossui.androidbackend.HitTestabilityControlContainer",
    extends: AndroidKit.FrameLayout.self
)
class HitTestabilityControlContainer: AndroidKit.FrameLayout {
    @JavaMethod
        @_nonoverride convenience init(
        _ activity: Activity?,
        child: AndroidKit.View?,
        isHitTestabilityEnabled: Bool = false,
        environment: JNIEnvironment? = nil
    )

    @JavaMethod
        func setHitTestabilityEnabled(_ newValue: Bool)
}
