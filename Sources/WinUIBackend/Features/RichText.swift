@_spi(Backends) import SwiftCrossUI
import Foundation
import WinUI
import WindowsFoundation
import UWP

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
        #if compiler(<6.4)
            fatalError(
                """
                Due to issues with AttributedString on Windows, rich text support on Windows requires Swift 6.4 or later.
                For details, see https://github.com/swiftlang/swift/issues/88132
                """
            )
        #else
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

                let resolvedFont = mergedAttributes.font?
                    .resolve(in: environment.fontResolutionContext) ?? environment.resolvedFont
                windowsRun.fontSize = resolvedFont.pointSize
                windowsRun.fontWeight.weight = resolvedFont.winUIFontWeight
                if resolvedFont.isItalic {
                    windowsRun.fontStyle = .italic
                }
                // TODO(bbrk24): handle font design and line height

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

                windowsRun.characterSpacing = Int32(
                    totalCharacterSpacingPx * 1000.0 / resolvedFont.pointSize
                )

                if let foregroundColor = mergedAttributes.foregroundColor {
                    let foregroundBrush = SolidColorBrush()
                    foregroundBrush.color = foregroundColor.resolve(in: environment).uwpColor
                    windowsRun.foreground = foregroundBrush
                }

                var textDecorations: TextDecorations = .none
                if mergedAttributes.isStrikethrough == true {
                    textDecorations.rawValue |= TextDecorations.strikethrough.rawValue
                }
                if mergedAttributes.isUnderlined == true {
                    textDecorations.rawValue |= TextDecorations.underline.rawValue
                }
                windowsRun.textDecorations = textDecorations

                // TODO: backgroundColor, baselineOffset, textAlignment
                // these have no direct equivalent in WinUI

                if let link = mergedAttributes.link {
                    let hyperlink = Hyperlink()
                    hyperlink.navigateUri = Uri(link.absoluteString)
                    hyperlink.inlines.append(windowsRun)

                    paragraph.inlines.append(hyperlink)
                } else {
                    paragraph.inlines.append(windowsRun)
                }
            }

            if maxLineHeight == 0.0 {
                maxLineHeight = environment.resolvedFont.lineHeight
            }

            return (paragraph, maxLineHeight)
        #endif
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
