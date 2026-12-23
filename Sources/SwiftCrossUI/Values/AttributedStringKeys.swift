import Foundation

extension AttributeScopes {
    public typealias SwiftCrossUIAttributes = _SwiftCrossUIAttributes
    public static var swiftCrossUI: SwiftCrossUIAttributes.Type { SwiftCrossUIAttributes.self }
}

extension AttributeDynamicLookup {
    public subscript<T: AttributedStringKey>(dynamicMember _: KeyPath<_SwiftCrossUIAttributes, T>)
        -> T
    {
        switch self {}
    }
}

public struct _SwiftCrossUIAttributes: AttributeScope {
    public let foundation: AttributeScopes.FoundationAttributes
    // SwiftUI also has `accessibility`, but that doesn't exist outside Apple platforms

    // TODO(bbrk24): Once Color is Codable, make these CodableAttributedStringKey
    public enum BackgroundColorAttribute: AttributedStringKey {
        public typealias Value = Color
        public static let name = "SwiftCrossUI.BackgroundColor"
    }

    public let backgroundColor: BackgroundColorAttribute

    public enum ForegroundColorAttribute: AttributedStringKey {
        public typealias Value = Color
        public static let name = "SwiftCrossUI.ForegroundColor"
    }

    public let foregroundColor: ForegroundColorAttribute

    public enum FontAttribute: AttributedStringKey {
        public typealias Value = Font
        public static let name = "SwiftCrossUI.Font"
    }

    public let font: FontAttribute

    public enum TrackingAttribute: CodableAttributedStringKey {
        public typealias Value = Double
        public static let name = "SwiftCrossUI.Tracking"
    }

    public let tracking: TrackingAttribute

    public enum BaselineOffsetAttribute: CodableAttributedStringKey {
        public typealias Value = Double
        public static let name = "SwiftCrossUI.BaselineOffset"
    }

    public let baselineOffset: BaselineOffsetAttribute

    public enum KerningAttribute: CodableAttributedStringKey {
        public typealias Value = Double
        public static let name = "SwiftCrossUI.Kern"
    }

    public let kern: KerningAttribute

    public enum StrikethroughStyleAttribute: AttributedStringKey {
        public typealias Value = Text.LineStyle
        public static let name = "SwiftCrossUI.StrikethroughStyle"
    }

    public let strikethroughStyle: StrikethroughStyleAttribute

    public enum UnderlineStyleAttribute: AttributedStringKey {
        public typealias Value = Text.LineStyle
        public static let name = "SwiftCrossUI.UnderlineStyle"
    }

    public let underlineStyle: UnderlineStyleAttribute

    public enum TextAlignmentAttribute: AttributedStringKey {
        public typealias Value = HorizontalAlignment
        public static let name = "SwiftCrossUI.TextAlignment"
    }

    public let textAlignment: TextAlignmentAttribute
}

extension EnvironmentValues {
    @_spi(Backends) public var attributes: AttributeContainer {
        var container = AttributeContainer().font(font)
            .textAlignment(multilineTextAlignment)

        if let foregroundColor {
            container = container.foregroundColor(foregroundColor)
        }

        return container
    }
}
