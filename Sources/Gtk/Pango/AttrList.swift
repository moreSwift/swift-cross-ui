import CGtk

public class AttrList {
    public let ptr: OpaquePointer

    public init() {
        self.ptr = pango_attr_list_new()
    }

    public init(pointer: OpaquePointer!) {
        self.ptr = pango_attr_list_ref(pointer)
    }

    deinit {
        pango_attr_list_unref(ptr)
    }

    public func insert(_ attribute: Attribute) {
        pango_attr_list_insert(ptr, pango_attribute_copy(attribute.ptr))
    }
}
