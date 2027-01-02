import AppKit

/// A wrapping label without an intrinsic content size. SwiftCrossUI measures and sizes
/// text views itself, so this stops AppKit from measuring every label again whenever
/// its width changes.
final class NSLabelTextField: NSTextField {
    override var intrinsicContentSize: NSSize {
        NSSize(width: NSView.noIntrinsicMetric, height: NSView.noIntrinsicMetric)
    }
}
