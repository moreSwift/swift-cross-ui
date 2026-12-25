import CGtk

public final class Attribute {
    public let ptr: UnsafeMutablePointer<PangoAttribute>

    public var startIndex: guint {
        get { ptr.pointee.start_index }
        set { ptr.pointee.start_index = newValue }
    }

    public var endIndex: guint {
        get { ptr.pointee.end_index }
        set { ptr.pointee.end_index = newValue }
    }

    public init(pointer: UnsafeMutablePointer<PangoAttribute>!) {
        self.ptr = pointer
    }

    deinit {
        pango_attribute_destroy(ptr)
    }

    public convenience init(fontFamily: String) {
        self.init(pointer: pango_attr_family_new(fontFamily))
    }

    public convenience init(style: PangoStyle) {
        self.init(pointer: pango_attr_style_new(style))
    }

    public convenience init(weight: PangoWeight.RawValue) {
        self.init(pointer: pango_attr_weight_new(PangoWeight(weight)))
    }

    public convenience init(fontSize: Double) {
        self.init(pointer: pango_attr_size_new(CInt(fontSize * Double(PANGO_SCALE))))
    }

    public convenience init(foregroundRed red: guint16, green: guint16, blue: guint16) {
        self.init(pointer: pango_attr_foreground_new(red, green, blue))
    }

    public convenience init(foregroundAlpha: guint16) {
        self.init(pointer: pango_attr_foreground_alpha_new(foregroundAlpha))
    }

    public convenience init(backgroundRed red: guint16, green: guint16, blue: guint16) {
        self.init(pointer: pango_attr_background_new(red, green, blue))
    }

    public convenience init(backgroundAlpha: guint16) {
        self.init(pointer: pango_attr_background_alpha_new(backgroundAlpha))
    }

    public convenience init(rise: Double) {
        self.init(pointer: pango_attr_rise_new(CInt(rise * Double(PANGO_SCALE))))
    }

    public convenience init(letterSpacing: Double) {
        self.init(pointer: pango_attr_letter_spacing_new(CInt(letterSpacing * Double(PANGO_SCALE))))
    }

    public convenience init(lineHeight: Double) {
        self.init(
            pointer: pango_attr_line_height_new_absolute(CInt(lineHeight * Double(PANGO_SCALE)))
        )
    }

    public convenience init(underline: PangoUnderline) {
        self.init(pointer: pango_attr_underline_new(underline))
    }

    public convenience init(strikethrough: Bool) {
        self.init(pointer: pango_attr_strikethrough_new(strikethrough ? 1 : 0))
    }
}
