import Foundation
import SwiftCrossUI

struct DictionaryView: View {
    let keysAndValues: [(key: String, value: PlistValue)]
    init(_ dictionary: [String: PlistValue]) {
        self.keysAndValues = dictionary.sorted { $0.key < $1.key }
    }

    var body: some View {
        let _: Void = print("DictionaryView.body: top level")
        VStack {
            ForEach(keysAndValues, id: \.key) { key, value in
                let _: Void = print("DictionaryView.body: in ForEach, key: \(key), value: \(value)")
                HStack(alignment: .center) {
                    VStack(alignment: .leading) {
                        Text(key).font(.headline)
                        LabeledValueView(value)
                    }
                    Spacer()
                }
                if key != keysAndValues.last?.key {
                    Divider()
                }
            }
        }
    }
}

struct ArrayView: View {
    let enumeratedArray: [(offset: Int, element: PlistValue)]
    init(_ array: [PlistValue]) {
        self.enumeratedArray = Array(array.enumerated())
    }

    var body: some View {
        let _: Void = print("ArrayView.body: top level")
        VStack {
            ForEach(enumeratedArray, id: \.offset) { offset, value in
                let _: Void = print("ArrayView.body: in ForEach, value: \(value)")
                LabeledValueView(value)
                if offset != enumeratedArray.last?.offset {
                    Divider()
                }
            }
        }
    }
}

struct LabeledValueView: View {
    let value: PlistValue
    init(_ value: PlistValue) {
        self.value = value
    }

    var typeDescription: String {
        switch value {
            case .string: "string"
            case .bool: "bool"
            case .real: "float"
            case .integer: "int"
            case .data: "data"
            case .date: "date"
            case .array: "array"
            case .dictionary: "dict"
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            HStack {
                Text("[\(typeDescription)]")
                Spacer()
            }
            .frame(width: 65)
            ValueView(value)
        }
    }
}

struct ValueView: View {
    let value: PlistValue
    init(_ value: PlistValue) {
        self.value = value
    }

    var body: some View {
        let _: Void = print("ValueView.body: value: \(value)")
        Group {
            switch value {
                case .bool(let bool):
                    Toggle("", isOn: .constant(bool))
                        .labelsHidden()
                        .toggleStyle(.switch)
                case .real(let double):
                    TextField(value: .constant(double))
                case .integer(let int):
                    TextField(value: .constant(int))
                case .string(let string):
                    TextField(text: .constant(string))
                case .data(let data):
                    TextEditor(text: .constant(data.base64EncodedString()))
                        .fontDesign(.monospaced)
                case .date(let date):
                    DatePicker(selection: .constant(date)) {}
                case .array(let array):
                    ArrayView(array)
                case .dictionary(let dictionary):
                    DictionaryView(dictionary)
            }
        }
        .disabled()
    }
}

extension Binding {
    static func constant(_ value: Value) -> Self {
        Binding(get: { value }, set: { _ in })
    }
}
