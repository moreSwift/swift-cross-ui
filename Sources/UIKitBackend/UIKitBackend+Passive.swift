@_spi(Backends) import SwiftCrossUI
import UIKit

extension UIKitBackend: BackendFeatures.RichText {
    private static func translateAttributes(
        from attributedString: AttributedString,
        environment: EnvironmentValues,
        defaultForegroundColor: UIColor = .label
    ) -> (text: NSAttributedString, maxLineHeight: Double) {
        let result = NSMutableAttributedString()
        var maxLineHeight = 0.0

        let environmentAttributes = environment.attributes

        for run in attributedString.runs {
            let paragraphStyle = NSMutableParagraphStyle()
            paragraphStyle.lineBreakMode = .byWordWrapping

            let text = String(attributedString[run.range].characters)
            let mergedAttributes = environmentAttributes.merging(
                run.attributes,
                mergePolicy: .keepNew
            )

            var uiForegroundColor: UIColor
            if let foregroundColor: Color = mergedAttributes.foregroundColor {
                uiForegroundColor = foregroundColor.resolve(in: environment).uiColor
            } else {
                uiForegroundColor = defaultForegroundColor
            }

            var attributesDictionary: [NSAttributedString.Key: Any] = [
                .paragraphStyle: paragraphStyle,
                .foregroundColor: uiForegroundColor
            ]

            if let backgroundColor: Color = mergedAttributes.backgroundColor {
                attributesDictionary[.backgroundColor] = backgroundColor.resolve(in: environment)
                    .uiColor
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

                attributesDictionary[.font] = resolvedFont.uiFont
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
                        .uiColor
                } else {
                    attributesDictionary[.strikethroughColor] = uiForegroundColor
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
                        .uiColor
                } else {
                    attributesDictionary[.underlineColor] = uiForegroundColor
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

    static func attributedString(
        text: String,
        environment: EnvironmentValues,
        defaultForegroundColor: UIColor = .label
    ) -> NSAttributedString {
        translateAttributes(
            from: AttributedString(text),
            environment: environment,
            defaultForegroundColor: defaultForegroundColor
        ).text
    }

    public func createTextView() -> Widget {
        WrapperWidget<TextView>()
    }

    public func updateTextView(
        _ textView: Widget,
        content: String,
        environment: EnvironmentValues
    ) {
        let wrapper = textView as! WrapperWidget<TextView>
        wrapper.child.overrideUserInterfaceStyle = environment.colorScheme.userInterfaceStyle
        wrapper.child.attributedText = UIKitBackend.attributedString(
            text: content,
            environment: environment
        )
        wrapper.child.isSelectable = environment.isTextSelectionEnabled
    }

    public func size(
        of text: String,
        whenDisplayedIn widget: Widget,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        return size(
            of: AttributedString(text),
            whenDisplayedIn: widget,
            proposedWidth: proposedWidth,
            proposedHeight: proposedHeight,
            environment: environment
        )
    }

    public func createRichTextView() -> Widget {
        createTextView()
    }

    public func size(
        of attributedText: AttributedString,
        whenDisplayedIn widget: Widget,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        let (attributedString, maxLineHeight) = UIKitBackend.translateAttributes(
            from: attributedText,
            environment: environment
        )

        let size = attributedString.boundingRect(
            with: CGSize(
                width: proposedWidth.map(Double.init) ?? .greatestFiniteMagnitude,
                height: proposedHeight.map(Double.init) ?? .greatestFiniteMagnitude
            ),
            options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
            context: nil
        )

        var height = size.height

        if let lineLimitSettings = environment.lineLimitSettings {
            let limitedHeight =
                Double(max(lineLimitSettings.limit, 1)) * maxLineHeight

            if limitedHeight < height || lineLimitSettings.reservesSpace {
                height = limitedHeight
            }
        }

        return SIMD2(
            Int(size.width.rounded(.awayFromZero)),
            Int(height.rounded(.awayFromZero))
        )
    }

    public func updateRichTextView(
        _ richTextView: Widget,
        content: AttributedString,
        environment: EnvironmentValues
    ) {
        let wrapper = richTextView as! WrapperWidget<TextView>
        wrapper.child.overrideUserInterfaceStyle = environment.colorScheme.userInterfaceStyle
        wrapper.child.attributedText = UIKitBackend.translateAttributes(
            from: content,
            environment: environment
        ).text
        wrapper.child.isSelectable = environment.isTextSelectionEnabled
    }

    public func createImageView() -> Widget {
        WrapperWidget<UIImageView>()
    }

    public func updateImageView(
        _ imageView: Widget,
        rgbaData: [UInt8],
        width: Int,
        height: Int,
        targetWidth: Int,
        targetHeight: Int,
        dataHasChanged: Bool,
        environment: EnvironmentValues
    ) {
        guard dataHasChanged else { return }
        let wrapper = imageView as! WrapperWidget<UIImageView>
        let ciImage = CIImage(
            bitmapData: Data(rgbaData),
            bytesPerRow: width * 4,
            size: CGSize(width: CGFloat(width), height: CGFloat(height)),
            format: .RGBA8,
            colorSpace: .init(name: CGColorSpace.sRGB)
        )
        wrapper.child.image = .init(ciImage: ciImage)
    }
}

extension UIKitBackend {
    public final class TextView: UIView {
        public var isSelectable: Bool = false

        public var attributedText: NSAttributedString {
            get {
                textStorage
            }
            set {
                textStorage.setAttributedString(newValue)
                setNeedsDisplay()
            }
        }

        public var text: String {
            attributedText.string
        }

        public var layoutManager: NSLayoutManager
        public var textStorage: NSTextStorage
        public var textContainer: NSTextContainer

        public override init(frame: CGRect) {
            layoutManager = NSLayoutManager()

            textStorage = NSTextStorage(attributedString: NSAttributedString(string: ""))
            textStorage.addLayoutManager(layoutManager)

            textContainer = NSTextContainer(size: frame.size)
            textContainer.lineBreakMode = .byTruncatingTail
            textContainer.lineFragmentPadding = 0
            layoutManager.addTextContainer(textContainer)

            super.init(frame: frame)

            isOpaque = false

            // Inspired by https://medium.com/kinandcartacreated/making-uilabel-accessible-5f3d5c342df4
            // Thank you to Sam Dods for the base idea
            #if !os(tvOS)
                let longPress = UILongPressGestureRecognizer(
                    target: self,
                    action: #selector(didLongPress)
                )
                addGestureRecognizer(longPress)
                isUserInteractionEnabled = true
            #endif
        }

        public required init?(coder aDecoder: NSCoder) {
            fatalError("init?(coder:) not implemented")
        }

        public override var canBecomeFirstResponder: Bool {
            isSelectable
        }

        public override func layoutSubviews() {
            super.layoutSubviews()
            if textContainer.size != bounds.size {
                textContainer.size = bounds.size
                setNeedsDisplay()
            }
        }

        public override func draw(_ rect: CGRect) {
            let range = layoutManager.glyphRange(for: textContainer)
            layoutManager.drawBackground(forGlyphRange: range, at: bounds.origin)
            layoutManager.drawGlyphs(forGlyphRange: range, at: bounds.origin)
        }

        @objc private func didLongPress(_ gesture: UILongPressGestureRecognizer) {
            #if !os(tvOS)
                guard
                    isSelectable,
                    gesture.state == .began,
                    !text.isEmpty
                else {
                    return
                }
                window?.endEditing(true)
                guard becomeFirstResponder() else { return }

                let menu = UIMenuController.shared
                if !menu.isMenuVisible {
                    menu.showMenu(from: self, rect: bounds)
                }
            #endif
        }

        public override func canPerformAction(_ action: Selector, withSender sender: Any?) -> Bool {
            return action == #selector(copy(_:))
        }

        private func cancelSelection() {
            #if !os(tvOS)
                let menu = UIMenuController.shared
                menu.hideMenu(from: self)
            #endif
        }

        @objc public override func copy(_ sender: Any?) {
            #if !os(tvOS)
                cancelSelection()
                let board = UIPasteboard.general
                board.string = text
            #endif
        }
    }
}
