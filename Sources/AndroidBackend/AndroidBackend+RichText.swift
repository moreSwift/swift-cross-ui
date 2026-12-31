@_spi(Backends) import SwiftCrossUI
import AndroidKit
import Foundation
import SwiftJava

// swiftlint:disable force_try
extension AndroidBackend: BackendFeatures.RichText {
    public func createRichTextView() -> Widget {
        createTextView()
    }

    private static func getSpanned(
        from attributedString: AttributedString,
        environment: EnvironmentValues
    ) -> AndroidKit.CharSequence {
        let string = charSequence(from: String(attributedString.characters))
        let spannable = SpannableString(string, environment: env)

        let flags = try! JavaClass<Spanned>().SPAN_INCLUSIVE_EXCLUSIVE
        let typefaceClass = try! JavaClass<AndroidKit.Typeface>()
        let typedValue = try! JavaClass<AndroidKit.TypedValue>()
        let layoutAlignment = try! JavaClass<Layout.Alignment>()
        let environmentAttributes = environment.attributes
        let displayMetrics = environment.androidActivity.getResources().getDisplayMetrics()

        var index: Int32 = 0
        for run in attributedString.runs {
            var endIndex = index + Int32(attributedString[run.range].utf16.count)
            defer { index = endIndex }

            let mergedAttributes = environmentAttributes.merging(
                run.attributes,
                mergePolicy: .keepNew
            )

            var spans = Array<JavaObject>()

            if let backgroundColor = mergedAttributes.backgroundColor {
                spans.append(
                    BackgroundColorSpan(
                        backgroundColor.resolve(in: environment).asColorInt(),
                        environment: env
                    )
                )
            }

            if let foregroundColor = mergedAttributes.foregroundColor {
                spans.append(
                    ForegroundColorSpan(
                        foregroundColor.resolve(in: environment).asColorInt(),
                        environment: env
                    )
                )
            }

            if let font = mergedAttributes.font {
                let resolvedFont = font.resolve(in: environment.fontResolutionContext)

                let baseTypeface =
                    switch resolvedFont.design {
                        case .default: typefaceClass.DEFAULT
                        case .monospaced: typefaceClass.MONOSPACE
                    }

                let weightInt: Int32 =
                    switch resolvedFont.weight {
                        case .ultraLight: 100
                        case .thin: 200
                        case .light: 300
                        case .regular: 400
                        case .medium: 500
                        case .semibold: 600
                        case .bold: 700
                        case .heavy: 800
                        case .black: 900
                    }

                spans.append(contentsOf: [
                    TypefaceSpan(
                        typefaceClass.create(baseTypeface, weightInt, resolvedFont.isItalic),
                        environment: env
                    ),
                    AbsoluteSizeSpan(
                        Int32(typedValue.applyDimension(
                            typedValue.COMPLEX_UNIT_SP,
                            Float(resolvedFont.pointSize),
                            displayMetrics
                        )),
                        environment: env
                    ),
                    LineHeightSpan.Standard(
                        Int32(typedValue.applyDimension(
                            typedValue.COMPLEX_UNIT_SP,
                            Float(resolvedFont.lineHeight),
                            displayMetrics
                        )),
                        environment: env
                    )
                ])
            }

            if mergedAttributes.isStrikethrough == true {
                spans.append(StrikethroughSpan(environment: env))
            }

            if mergedAttributes.isUnderlined == true {
                spans.append(UnderlineSpan(environment: env))
            }

            if let textAlignment = mergedAttributes.textAlignment {
                let alignment = switch textAlignment {
                    case .center: layoutAlignment.ALIGN_CENTER
                    case .leading: layoutAlignment.ALIGN_NORMAL
                    case .trailing: layoutAlignment.ALIGN_OPPOSITE
                }

                spans.append(AlignmentSpan.Standard(alignment, environment: env))
            }

            if let link = mergedAttributes.link {
                spans.append(URLSpan(link.absoluteString, environment: env))
            }

            // TODO(bbrk24): tracking, baselineOffset, and kern

            for span in spans {
                spannable.setSpan(span, index, endIndex, flags)
            }
        }

        return spannable.as(CharSequence.self)!
    }

    public func size(
        of attributedText: AttributedString,
        whenDisplayedIn widget: Widget,
        proposedWidth: Int?,
        proposedHeight: Int?,
        environment: EnvironmentValues
    ) -> SIMD2<Int> {
        let widget = createRichTextView()
        updateRichTextView(widget, content: attributedText, environment: environment)

        // 0x80000000 = View.MeasureSpec.AT_MOST
        // 0x3FFFFFFF = View.MeasureSpec.makeMeasureSpec(Int32.max, View.MeasureSpec.UNSPECIFIED)
        let widthSpec =
            if let proposedWidth {
                Int32(
                    bitPattern: 0x80000000 |
                        UInt32(Double(proposedWidth) * environment.windowScaleFactor) & ~0x40000000
                )
            } else {
                0x3FFFFFFF as Int32
            }
        let heightSpec =
            if let proposedHeight {
                Int32(Double(proposedHeight) * environment.windowScaleFactor)
            } else {
                0x3FFFFFFF as Int32
            }

        widget.measure(widthSpec, heightSpec)
        let width = Double(widget.getMeasuredWidth()) / environment.windowScaleFactor
        let height = Double(widget.getMeasuredHeight()) / environment.windowScaleFactor
        return SIMD2(Int(width.rounded(.up)), Int(height.rounded(.up)))
    }

    public func updateRichTextView(
        _ richTextView: Widget,
        content: AttributedString,
        environment: EnvironmentValues
    ) {
        let textView = richTextView.as(AndroidKit.TextView.self)!
        textView.setText(Self.getSpanned(from: content, environment: environment))
    }
}
