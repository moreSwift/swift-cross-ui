import DefaultBackend
import Foundation
import SwiftCrossUI

#if canImport(SwiftBundlerRuntime)
    import SwiftBundlerRuntime
#endif

@main
@HotReloadable
struct RichTextApp: App {
    var body: some Scene {
        WindowGroup("RichTextApp") {
            #hotReloadable {
                Text(
                    AttributedString(
                        "big red text ",
                        attributes: AttributeContainer().foregroundColor(Color.red)
                            .font(Font.largeTitle)
                    )
                        + AttributedString(
                            "small blue text",
                            attributes: AttributeContainer().foregroundColor(Color.blue)
                                .font(Font.caption)
                        )
                )
            }
        }
    }
}
