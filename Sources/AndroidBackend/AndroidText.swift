import SwiftJava
import AndroidGraphics

@JavaInterface("android.text.Spanned")
struct Spanned {}

extension JavaClass where JavaClass_T == Spanned {
    @JavaStaticField(isFinal: true)
    var SPAN_INCLUSIVE_EXCLUSIVE: Int32
}

@JavaClass(
    "android.text.SpannableString",
    implements: CharSequence.self,
    Spanned.self
)
public class SpannableString: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ source: CharSequence?,
        environment: JNIEnvironment? = nil
    )

    @JavaMethod
    func setSpan(
        _ what: JavaObject?,
        _ start: Int32,
        _ end: Int32,
        _ flags: Int32
    )
}

@JavaClass("android.text.Layout")
public class Layout: JavaObject {
    @JavaClass("android.text.Layout$Alignment")
    public class Alignment: JavaObject {}
}

extension JavaClass where JavaClass_T == Layout.Alignment {
    @JavaStaticField(isFinal: true)
    var ALIGN_CENTER: Layout.Alignment!

    @JavaStaticField(isFinal: true)
    var ALIGN_NORMAL: Layout.Alignment!

    @JavaStaticField(isFinal: true)
    var ALIGN_OPPOSITE: Layout.Alignment!
}

@JavaClass("android.text.style.BackgroundColorSpan")
public class BackgroundColorSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ color: Int32,
        environment: JNIEnvironment? = nil
    )
}

@JavaClass("android.text.style.ForegroundColorSpan")
public class ForegroundColorSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ color: Int32,
        environment: JNIEnvironment? = nil
    )
}

@JavaClass("android.text.style.TypefaceSpan")
public class TypefaceSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ typeface: Typeface?,
        environment: JNIEnvironment? = nil
    )
}

@JavaClass("android.text.style.AbsoluteSizeSpan")
public class AbsoluteSizeSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ size: Int32,
        environment: JNIEnvironment? = nil
    )
}

@JavaInterface("android.text.style.LineHeightSpan")
public struct LineHeightSpan {
    @JavaClass(
        "android.text.style.LineHeightSpan$Standard",
        implements: LineHeightSpan.self
    )
    public class Standard: JavaObject {
        @JavaMethod
        @_nonoverride convenience init(
            _ size: Int32,
            environment: JNIEnvironment? = nil
        )
    }
}

@JavaClass("android.text.style.StrikethroughSpan")
public class StrikethroughSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        environment: JNIEnvironment? = nil
    )
}

@JavaClass("android.text.style.UnderlineSpan")
public class UnderlineSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        environment: JNIEnvironment? = nil
    )
}

@JavaInterface("android.text.style.AlignmentSpan")
public struct AlignmentSpan {
    @JavaClass(
        "android.text.style.AlignmentSpan$Standard",
        implements: AlignmentSpan.self
    )
    public class Standard: JavaObject {
        @JavaMethod
        @_nonoverride convenience init(
            _ align: Layout.Alignment?,
            environment: JNIEnvironment? = nil
        )
    }
}

@JavaClass("android.text.style.URLSpan")
public class URLSpan: JavaObject {
    @JavaMethod
    @_nonoverride convenience init(
        _ url: String,
        environment: JNIEnvironment? = nil
    )
}
