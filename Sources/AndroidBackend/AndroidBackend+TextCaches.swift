import AndroidKit
import DequeModule
@_spi(Backends) import SwiftCrossUI

/// A dictionary that keeps at most `capacity` entries: adding one beyond that
/// drops the one added first.
struct FIFOCache<Key: Hashable, Value> {
    private var values: [Key: Value] = [:]
    /// The keys, oldest first.
    private var order = Deque<Key>()
    let capacity: Int

    init(capacity: Int) {
        self.capacity = capacity
    }

    subscript(key: Key) -> Value? {
        values[key]
    }

    mutating func insert(_ value: Value, for key: Key) {
        guard values.updateValue(value, forKey: key) == nil else {
            // Already cached: replaced, keeping its place.
            return
        }
        order.append(key)
        if order.count > capacity {
            values[order.removeFirst()] = nil
        }
    }
}

/// Values kept per widget, so that updates which change nothing can skip
/// their JNI calls.
///
/// Entries hold their widget weakly: a widget that's gone, or another one
/// that happens to get the same object identifier, reads as having no entry.
final class WidgetTable<Value> {
    private struct Entry {
        weak var widget: AndroidKit.View?
        var value: Value
    }

    private var entries: [ObjectIdentifier: Entry] = [:]
    /// The size at which entries for widgets that are gone are dropped.
    private var pruneThreshold = 512

    subscript(widget: AndroidKit.View) -> Value? {
        get {
            guard
                let entry = entries[ObjectIdentifier(widget)],
                entry.widget === widget
            else {
                return nil
            }
            return entry.value
        }
        set {
            guard let newValue else {
                entries[ObjectIdentifier(widget)] = nil
                return
            }
            entries[ObjectIdentifier(widget)] = Entry(widget: widget, value: newValue)
            if entries.count > pruneThreshold {
                entries = entries.filter { $0.value.widget != nil }
                pruneThreshold = max(512, entries.count * 2)
            }
        }
    }
}

extension AndroidBackend {
    /// What a text view was last updated to show (`updateTextView`).
    struct TextViewState {
        var content: String
        var style: TextStyleKey
    }

    /// Everything a ``TextStyle`` is made from, other than the display's
    /// metrics, which stay the same for the activity's lifetime.
    struct TextStyleKey: Hashable {
        var font: SwiftCrossUI.Font.Resolved
        var alignment: HorizontalAlignment
        var color: Int32
    }

    /// Everything that decides the size of a text.
    struct TextSizeKey: Hashable {
        var text: String
        var style: TextStyleKey
        var proposedWidth: Int?
        var proposedHeight: Int?
        var scale: Double
    }

    /// The most text sizes kept, the oldest dropped first. Layout measures a
    /// text at a few proposed sizes per update, so this should be at least a
    /// few times the number of texts on screen.
    static let maxTextSizeCacheSize = 2000

    /// The most text styles kept, the oldest dropped first: one per font,
    /// alignment and color in use. Each holds a JNI global reference to a
    /// typeface, of which a process can only have a limited number.
    static let maxTextStyleCacheSize = 256

    /// Texts longer than this, in UTF-8 bytes, are measured each time rather
    /// than cached: they're rare, and caching them would let the cache's
    /// memory grow with the texts' length.
    static let maxCachedTextLength = 1000

    func textStyleKey(for environment: EnvironmentValues) -> TextStyleKey {
        TextStyleKey(
            font: environment.resolvedFont,
            alignment: environment.multilineTextAlignment,
            color: environment.suggestedForegroundColor.resolve(in: environment).asColorInt()
        )
    }
}
