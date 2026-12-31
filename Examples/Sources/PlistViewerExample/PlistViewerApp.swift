import DefaultBackend
import Foundation
import SwiftCrossUI

#if canImport(SwiftBundlerRuntime)
    import SwiftBundlerRuntime
#endif

enum AppState {
    case noFileOpened
    case plistOpened(URL, PlistValue)
    case error(any Error)
}

enum PlistValue {
    case string(String)
    case bool(Bool)
    case real(Double)
    case integer(Int)
    case data(Data)
    case date(Date)
    case array([PlistValue])
    case dictionary([String: PlistValue])

    init(_ plist: Any) {
        self = switch plist {
            // `NSNumber` is a class cluster; the exact type of an instance depends on the type of
            // data contained within. So we check if the underlying type of our instance is the
            // same as that of one created with a boolean value.
            //
            // Issues with other possible checks:
            // - `let bool as Bool` will also match integer/float values of 1 or 0.
            // - Checking for an `objCType` of `B` doesn't work at all (that corresponds to a
            //   C++ `bool`, which `PropertyListSerialization` doesn't seem to use).
            // - Checking against `kCFBooleanTrue` or `kCFBooleanFalse` doesn't work on Windows
            //   since CoreFoundation isn't available on that platform.
            case let bool as NSNumber where type(of: bool) == type(of: NSNumber(value: true)):
                .bool(Bool(truncating: bool))
            // An `NSNumber` created with a `Double` value will have an `objCType` of `"d"`.
            //
            // Issues with other possible checks:
            // - `let float as Double` will also match integer values.
            // - Calling `CFNumberIsFloatType` doesn't work on Windows since CoreFoundation isn't
            //   available on that platform.
            case let float as NSNumber where String(cString: float.objCType) == "d":
                .real(Double(truncating: float))
            case let int as Int:
                .integer(int)
            case let string as String:
                .string(string)
            case let date as Date:
                .date(date)
            case let data as Data:
                .data(data)
            case let array as [Any]:
                .array(array.map(PlistValue.init))
            case let dictionary as [String: Any]:
                .dictionary(dictionary.mapValues(PlistValue.init))
            default:
                fatalError("unsupported plist value type \(type(of: plist))")
        }
    }
}

@main
@HotReloadable
struct PlistViewerApp: App {
    @State private var appState: AppState = .noFileOpened

    @Environment(\.chooseFile) private var chooseFile
    @Environment(\.openWindow) private var openWindow

    func readPlist(from url: URL) throws -> PlistValue {
        let data = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        return PlistValue(plist)
    }

    func openFile() async {
        guard let url = await chooseFile() else { return }
        do {
            let plist = try readPlist(from: url)
            appState = .plistOpened(url, plist)
        } catch {
            appState = .error(error)
        }
        openWindow(id: "main")
    }

    var windowTitle: String {
        switch appState {
            case .plistOpened(let url, _):
                "\(url.lastPathComponent) – PlistViewerExample"
            case .error, .noFileOpened:
                "PlistViewerExample"
        }
    }

    var body: some Scene {
        Window(windowTitle, id: "main") {
            #hotReloadable {
                switch appState {
                    case .noFileOpened:
                        Text("Please open a property list file (File → Open…).")
                        Button("Open File…") {
                            Task { await openFile() }
                        }
                    case .error(let error):
                        Text("Invalid property list file").font(.title)
                        Text("\(error)").fontDesign(.monospaced)
                    case .plistOpened(_, let plist):
                        ScrollView {
                            ValueView(plist)
                        }
                }
            }
            .padding()
        }
        .defaultLaunchBehavior(.presented)
        .commands {
            CommandMenu("File") {
                Button("Open…") {
                    Task { await openFile() }
                }
            }
        }
    }
}

struct DictionaryView: View {
    let keysAndValues: [(key: String, value: PlistValue)]
    init(_ dictionary: [String: PlistValue]) {
        self.keysAndValues = dictionary.sorted { $0.key < $1.key }
    }

    var body: some View {
        VStack {
            ForEach(keysAndValues, id: \.key) { key, value in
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
        VStack {
            ForEach(enumeratedArray, id: \.offset) { offset, value in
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
            case .integer: "integer"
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
