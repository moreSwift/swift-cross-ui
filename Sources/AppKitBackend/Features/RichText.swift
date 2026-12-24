@_spi(Backends) import SwiftCrossUI
import AppKit

extension AppKitBackend: BackendFeatures.RichText {
    public func createRichTextView() -> NSView {
        createTextView()
    }

    static func translateAttributes(
        from attributedString: AttributedString,
        environment: EnvironmentValues,
        useTextColor: Bool
    ) -> (text: NSAttributedString, maxLineHeight: Double) {
        let result = NSMutableAttributedString()
        var maxLineHeight = 0.0

        let environmentAttributes = environment.attributes

        for run in attributedString.runs {
            let paragraphStyle = NSMutableParagraphStyle()

            let text = String(attributedString[run.range].characters)
            let mergedAttributes = environmentAttributes.merging(
                run.attributes,
                mergePolicy: .keepNew
            )

            var nsForegroundColor: NSColor
            if useTextColor, let foregroundColor: Color = mergedAttributes.foregroundColor {
                nsForegroundColor = foregroundColor.resolve(in: environment).nsColor
            } else {
                nsForegroundColor = .textColor
            }

            var attributesDictionary: [NSAttributedString.Key: Any] = [
                .paragraphStyle: paragraphStyle,
                .foregroundColor: nsForegroundColor
            ]

            if let backgroundColor: Color = mergedAttributes.backgroundColor {
                attributesDictionary[.backgroundColor] = backgroundColor.resolve(in: environment)
                    .nsColor
            }

            if let attributeFont: Font = mergedAttributes.font {
                let resolvedFont = attributeFont.resolve(in: environment.fontResolutionContext)

                if resolvedFont.lineHeight > maxLineHeight {
                    maxLineHeight = resolvedFont.lineHeight
                }

                // This is definitely what these properties were intended for
                paragraphStyle.minimumLineHeight = CGFloat(resolvedFont.lineHeight)
                paragraphStyle.maximumLineHeight = CGFloat(resolvedFont.lineHeight)
                paragraphStyle.lineSpacing = 0

                attributesDictionary[.font] = font(for: resolvedFont)
            }

            if let tracking: Double = mergedAttributes.tracking {
                attributesDictionary[.tracking] = NSNumber(value: tracking)
            }

            if let baselineOffset: Double = mergedAttributes.baselineOffset {
                attributesDictionary[.baselineOffset] = NSNumber(value: baselineOffset)
            }

            if let kerning: Double = mergedAttributes.kern {
                attributesDictionary[.kern] = NSNumber(value: kerning)
            }

            if let strikethroughStyle: Text.LineStyle = mergedAttributes.strikethroughStyle {
                if let color = strikethroughStyle.color {
                    attributesDictionary[.strikethroughColor] = color.resolve(in: environment)
                        .nsColor
                } else {
                    attributesDictionary[.strikethroughColor] = nsForegroundColor
                }

                attributesDictionary[.strikethroughStyle] = switch strikethroughStyle.patternKind {
                    case .solid: NSNumber(value: NSUnderlineStyle.single.rawValue)
                    case .dot: NSNumber(value: NSUnderlineStyle.patternDot.rawValue)
                    case .dash: NSNumber(value: NSUnderlineStyle.patternDash.rawValue)
                    case .dashDot: NSNumber(value: NSUnderlineStyle.patternDashDot.rawValue)
                    case .dashDotDot: NSNumber(value: NSUnderlineStyle.patternDashDotDot.rawValue)
                }
            }

            if let underlineStyle: Text.LineStyle = mergedAttributes.underlineStyle {
                if let color = underlineStyle.color {
                    attributesDictionary[.underlineColor] = color.resolve(in: environment)
                        .nsColor
                } else {
                    attributesDictionary[.underlineColor] = nsForegroundColor
                }

                attributesDictionary[.underlineStyle] = switch underlineStyle.patternKind {
                    case .solid: NSNumber(value: NSUnderlineStyle.single.rawValue)
                    case .dot: NSNumber(value: NSUnderlineStyle.patternDot.rawValue)
                    case .dash: NSNumber(value: NSUnderlineStyle.patternDash.rawValue)
                    case .dashDot: NSNumber(value: NSUnderlineStyle.patternDashDot.rawValue)
                    case .dashDotDot: NSNumber(value: NSUnderlineStyle.patternDashDotDot.rawValue)
                }
            }

            if let textAlignment = mergedAttributes.textAlignment {
                paragraphStyle.alignment =
                    switch textAlignment {
                        case .leading:
                            .left
                        case .center:
                            .center
                        case .trailing:
                            .right
                    }
            }

            if let link = mergedAttributes.link {
                attributesDictionary[.link] = link as NSURL
            }

            result.append(NSAttributedString(string: text, attributes: attributesDictionary))
        }

        if maxLineHeight == 0.0 {
            maxLineHeight = environment.resolvedFont.lineHeight
        }

        return (result, maxLineHeight)
    }

    public func size(
        of attributedText: AttributedString,
        whenDisplayedIn widget: NSView,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        let proposedSize = NSSize(
            width: proposedWidth.map(Double.init) ?? .greatestFiniteMagnitude,
            height: proposedHeight.map(Double.init) ?? .greatestFiniteMagnitude
        )

        let (text, maxLineHeight) = Self.translateAttributes(
            from: attributedText,
            environment: environment,
            useTextColor: false
        )

        let rect = text
            .boundingRect(
                with: proposedSize,
                options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                context: nil
            )

        var height = rect.size.height

        if let lineLimitSettings = environment.lineLimitSettings {
            let limitedHeight =
                Double(max(lineLimitSettings.limit, 1)) * maxLineHeight

            if limitedHeight < height || lineLimitSettings.reservesSpace {
                height = limitedHeight
            }
        }

        return SIMD2(
            Int(rect.size.width.rounded(.awayFromZero)),
            Int(height.rounded(.awayFromZero))
        )
    }

    public func updateRichTextView(
        _ richTextView: NSView,
        content: AttributedString,
        environment: EnvironmentValues
    ) {
        let field = richTextView as! NSTextField
        field.attributedStringValue = Self.translateAttributes(
            from: content,
            environment: environment,
            useTextColor: true
        )
        if field.isSelectable && !environment.isTextSelectionEnabled {
            field.abortEditing()
        }
        field.isSelectable = environment.isTextSelectionEnabled
    }
}
