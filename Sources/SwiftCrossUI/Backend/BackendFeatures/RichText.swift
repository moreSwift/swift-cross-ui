import Foundation

extension BackendFeatures {
    @MainActor
    public protocol RichText: TextViews {
        func createRichTextView() -> Widget

        func size(
            of attributedText: AttributedString,
            whenDisplayedIn widget: Widget,
            proposedWidth: Int?,
            proposedHeight: Int?,
            environment: EnvironmentValues
        ) -> SIMD2<Int>

        func updateRichTextView(
            _ richTextView: Widget,
            content: AttributedString,
            environment: EnvironmentValues
        )
    }
}
