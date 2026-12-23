@_spi(Backends) import SwiftCrossUI
import Foundation
import WinUI
import WindowsFoundation

// AttributedString.runs causes linker errors in Swift <6.4
// https://github.com/swiftlang/swift/issues/88132

#if false
extension WinUIBackend: BackendFeatures.RichText {
    public func createRichTextView() -> Widget {
        let widget = RichTextBlock()
        widget.textTrimming = .characterEllipsis
        return widget
    }

    private func paragraph(
        for attributedString: AttributedString,
        environment: EnvironmentValues
    ) -> (block: Paragraph, maxLineHeight: Double) {
        let paragraph = Paragraph()
        var maxLineHeight = 0.0

        let environmentAttributes = environment.attributes

        for foundationRun in attributedString.runs {
            let mergedAttributes = environmentAttributes.merging(
                foundationRun.attributes,
                mergePolicy: .keepNew
            )

            let windowsRun = Run()
            windowsRun.text = String(attributedString[foundationRun.range].characters)

            let resolvedFont = mergedAttributes.font?.resolve(in: environment.fontResolutionContext) ?? environment.resolvedFont
            windowsRun.fontSize = resolvedFont.pointSize
            windowsRun.fontWeight.weight = resolvedFont.winUIFontWeight
            if resolvedFont.isItalic {
                windowsRun.fontStyle = .italic
            }
            // TODO(bbrk24): Font design handling (monospace vs normal)
            // TODO: figure out how to apply line height

            if resolvedFont.lineHeight > maxLineHeight {
                maxLineHeight = resolvedFont.lineHeight
            }

            // In typesetting, kerning is specific to the pair of characters and tracking is global.
            // That doesn't matter when you're setting it on a range of text anyways. In
            // AppKit/UIKit, they do the same thing but handle some edge cases with text wrapping
            // differently. WinUI has no equivalent concept, so just combine them.
            var totalCharacterSpacingPx = 0.0
            if let kerning = mergedAttributes.kern {
                totalCharacterSpacingPx += kerning
            }
            if let tracking = mergedAttributes.tracking {
                totalCharacterSpacingPx += tracking
            }

            windowsRun.characterSpacing = Int32(totalCharacterSpacingPx * 1000.0 / resolvedFont.pointSize)

            if let foregroundColor = mergedAttributes.foregroundColor {
                let foregroundBrush = SolidColorBrush()
                foregroundBrush.color = foregroundColor.resolve(in: environment).uwpColor
                windowsRun.foreground = foregroundBrush
            }

            // TODO: backgroundColor, strikethroughStyle, underlineStyle, baselineOffset, textAlignment
            // these have no direct equivalent in WinUI

            paragraph.inlines.append(windowsRun)
        }

        if maxLineHeight == 0.0 {
            maxLineHeight = environment.resolvedFont.lineHeight
        }

        return (paragraph, maxLineHeight)
    }

    public func size(
        of attributedText: AttributedString,
        whenDisplayedIn widget: Widget,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        let richTextBlock = widget as! RichTextBlock

        let (paragraph, maxLineHeight) = paragraph(for: attributedText, environment: environment)
        
        richTextBlock.blocks.clear()
        richTextBlock.blocks.append(paragraph)

        var size = Self.measure(
            richTextBlock,
            proposedWidth: proposedWidth,
            proposedHeight: proposedHeight
        )

        var usedHeight = size.y

        if let lineLimitSettings = environment.lineLimitSettings {
            let height = Int(
                Double(max(lineLimitSettings.limit, 1)) * maxLineHeight
            )

            if height < usedHeight || lineLimitSettings.reservesSpace {
                usedHeight = height
            }
        }

        size.y = max(usedHeight, Int(maxLineHeight))
        return size
    }

    public func updateRichTextView(
        _ richTextView: Widget,
        content: AttributedString,
        environment: EnvironmentValues
    ) {
        let richTextBlock = richTextView as! RichTextBlock
        richTextBlock.blocks.clear()
        richTextBlock.blocks.append(paragraph(for: content, environment: environment).block)
        richTextBlock.isTextSelectionEnabled = environment.isTextSelectionEnabled
    }
}
#endif
