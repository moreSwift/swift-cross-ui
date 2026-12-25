import AppKit
@_spi(Backends) import SwiftCrossUI

extension AppKitBackend: BackendFeatures.TextViews {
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

    public func createTextView() -> Widget {
        let field = NSTextField(wrappingLabelWithString: "")
        // Somewhat unintuitively, this changes the behaviour of the text field even
        // though it's not editable. It prevents the text from resetting to default
        // styles when clicked (yeah that happens...)
        field.allowsEditingTextAttributes = true
        field.isSelectable = false
        field.cell?.truncatesLastVisibleLine = true
        return field
    }

    public func updateTextView(
        _ textView: Widget,
        content: String,
        environment: EnvironmentValues
    ) {
        let field = textView as! NSTextField
        field.attributedStringValue = Self.attributedString(for: content, in: environment)
        if field.isSelectable && !environment.isTextSelectionEnabled {
            field.abortEditing()
        }
        field.isSelectable = environment.isTextSelectionEnabled
    }

    static func attributedString(
        for text: String,
        in environment: EnvironmentValues,
        useTextColor: Bool = false
    ) -> NSAttributedString {
        translateAttributes(
            from: AttributedString(text),
            environment: environment,
            useTextColor: useTextColor
        ).text
    }

    static func font(for font: Font.Resolved) -> NSFont {
        let size = CGFloat(font.pointSize)
        let weight = weight(for: font.weight)

        let nsFont: NSFont
        switch font.identifier.kind {
            case .system:
                switch font.design {
                    case .default:
                        nsFont = NSFont.systemFont(ofSize: size, weight: weight)
                    case .monospaced:
                        nsFont = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
                }
        }

        if font.isItalic {
            return NSFontManager.shared.convert(nsFont, toHaveTrait: .italicFontMask)
        } else {
            return nsFont
        }
    }

    static func weight(for weight: Font.Weight) -> NSFont.Weight {
        switch weight {
            case .thin:
                .thin
            case .ultraLight:
                .ultraLight
            case .light:
                .light
            case .regular:
                .regular
            case .medium:
                .medium
            case .semibold:
                .semibold
            case .bold:
                .bold
            case .black:
                .black
            case .heavy:
                .heavy
        }
    }
}

extension NSColor {
    /// Makes AppKit not apply vibrancy changes to the given color.
    static func overridingVibrancy(with color: NSColor) -> NSColor {
        NSColor(name: nil) { _ in
            color
        }
    }
}
