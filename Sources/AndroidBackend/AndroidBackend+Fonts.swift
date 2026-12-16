import AndroidKit
@_spi(Backends) import SwiftCrossUI
import SwiftJava

extension AndroidKit.TextView {
    @JavaMethod
    func setTypeface(_ tf: AndroidKit.Typeface?)
}

// swiftlint:disable force_try
extension AndroidBackend {
    struct TextStyle {
        var color: Int32
        var fontSize: Float
        var lineHeightPixels: Int32
        var typeface: AndroidKit.Typeface
        var multilineTextAlignment: Int32

        func apply(to textView: AndroidKit.TextView) {
            let typedValue = try! JavaClass<AndroidKit.TypedValue>()

            textView.setTypeface(typeface)
            textView.setTextColor(color)
            textView.setTextSize(typedValue.COMPLEX_UNIT_SP, fontSize)
            textView.setLineHeight(lineHeightPixels)
            textView.setGravity(multilineTextAlignment)
        }
    }

    /// The style of text in `environment`, made once per font, alignment and
    /// color: making it looks up Java classes and creates a typeface.
    func getTextStyle(from environment: EnvironmentValues) -> TextStyle {
        getTextStyle(for: textStyleKey(for: environment), in: environment)
    }

    func getTextStyle(for key: TextStyleKey, in environment: EnvironmentValues) -> TextStyle {
        if let style = textStyles[key] {
            return style
        }
        let style = makeTextStyle(from: environment)
        textStyles.insert(style, for: key)
        return style
    }

    private func makeTextStyle(from environment: EnvironmentValues) -> TextStyle {
        let resolvedFont = environment.resolvedFont

        let typefaceClass = try! JavaClass<AndroidKit.Typeface>()

        let baseTypeface =
            switch resolvedFont.design {
                case .default: typefaceClass.DEFAULT
                case .monospaced: typefaceClass.MONOSPACE
            }

        let gravityClass = try! JavaClass<AndroidKit.Gravity>()

        let textAlignment =
            switch environment.multilineTextAlignment {
                case .leading: gravityClass.LEFT
                case .center: gravityClass.CENTER_HORIZONTAL
                case .trailing: gravityClass.RIGHT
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

        let typeface = typefaceClass.create(baseTypeface, weightInt, resolvedFont.isItalic)!

        let colorInt = environment.suggestedForegroundColor.resolve(in: environment).asColorInt()

        let typedValue = try! JavaClass<AndroidKit.TypedValue>()

        let lineHeightPixels = Int32(
            typedValue.applyDimension(
                typedValue.COMPLEX_UNIT_SP,
                Float(resolvedFont.lineHeight),
                environment.androidActivity.getResources().getDisplayMetrics()
            )
        )

        return TextStyle(
            color: colorInt,
            fontSize: Float(resolvedFont.pointSize),
            lineHeightPixels: lineHeightPixels,
            typeface: typeface,
            multilineTextAlignment: textAlignment
        )
    }

    /// The sizes of the text styles, resolved once each:
    /// `EnvironmentValues.resolvedFont` asks for them for every text on every
    /// update, and each answer takes JNI calls. They're in sp, so they don't
    /// change with the system's font size (the text views apply it); see
    /// `setRootEnvironmentChangeHandler` for when they'd need clearing.
    public func resolveTextStyle(
        _ textStyle: SwiftCrossUI.Font.TextStyle
    ) -> SwiftCrossUI.Font.TextStyle.Resolved {
        if let resolved = resolvedTextStyles[textStyle] {
            return resolved
        }
        let resolved = makeResolvedTextStyle(textStyle)
        resolvedTextStyles[textStyle] = resolved
        return resolved
    }

    private func makeResolvedTextStyle(
        _ textStyle: SwiftCrossUI.Font.TextStyle
    ) -> SwiftCrossUI.Font.TextStyle.Resolved {
        // Android seems to only have four distinct built-in font sizes. These ratios were chosen
        // to more closely match iOS while still respecting system font size preferences.
        let textSize =
            switch textStyle {
                case .largeTitle: helpers.getLargeTextSize(Self.activity) * 1.53
                case .title: helpers.getLargeTextSize(Self.activity) * 1.29
                case .title2: helpers.getLargeTextSize(Self.activity)
                case .title3: helpers.getTitleTextSize(Self.activity)
                case .headline: helpers.getMediumTextSize(Self.activity)
                case .subheadline: helpers.getSmallTextSize(Self.activity) * 1.15
                case .body: helpers.getMediumTextSize(Self.activity)
                case .callout: helpers.getMediumTextSize(Self.activity) * 0.941
                case .caption: helpers.getSmallTextSize(Self.activity) * 0.923
                case .caption2: helpers.getSmallTextSize(Self.activity) * 0.846
                case .footnote: helpers.getSmallTextSize(Self.activity)
            }

        // Android's default system styles all seem to have line height = font size, which doesn't
        // match any other platform and can be a bit cramped. The 1.15 here is somewhat arbitrary
        // but makes it match other platforms a bit more closely.
        let lineHeight = Double(textSize) * 1.15

        return SwiftCrossUI.Font.TextStyle.Resolved(
            pointSize: Double(textSize),
            weight: textStyle == .headline ? .semibold : .regular,
            emphasizedWeight: .semibold,
            lineHeight: lineHeight
        )
    }
}

extension TextView {
    @JavaMethod
    open func setGravity(_ arg0: Int32)
}
