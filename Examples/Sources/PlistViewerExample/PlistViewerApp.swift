import DefaultBackend
import Foundation
import SwiftCrossUI

#if canImport(SwiftBundlerRuntime)
    import SwiftBundlerRuntime
#endif

enum AppState {
    case noFileOpened
    case plistOpened(PlistValue)
    case error(any Error)
}

enum PlistValue: Hashable {
    case string(String)
    case bool(Bool)
    case real(Double)
    case integer(Int)
    case data(Data)
    case date(Date)
    case array([PlistValue])
    case dictionary([String: PlistValue])

    init(_ rawPlist: AnyHashable) {
        switch rawPlist {
        case let value as NSNumber where value === kCFBooleanTrue || value === kCFBooleanFalse:
            self = .bool(value.boolValue)
        case let value as NSNumber where String(cString: value.objCType) == "d":
            self = .real(value.doubleValue)
        case let value as NSNumber:
            self = .integer(value.intValue)

        case let value as String: self = .string(value)
        case let value as Date: self = .date(value)
        case let value as Data: self = .data(value)

        case let value as [AnyHashable]:
            self = .array(value.map(PlistValue.init))
        case let value as [String: AnyHashable]:
            self = .dictionary(value.mapValues(PlistValue.init))

        default:
            fatalError("unsupported plist value type \(type(of: rawPlist))")
        }
    }

    var typeDescription: String {
        switch self {
        case .string: "string"
        case .bool: "boolean"
        case .real: "real number"
        case .integer: "integer"
        case .data: "base-64 encoded binary data"
        case .date: "date"
        case .array: "array"
        case .dictionary: "dictionary"
        }
    }
}

@main
@HotReloadable
struct PlistViewerApp: App {
    @State private var appState: AppState = .noFileOpened

    @Environment(\.chooseFile) private var chooseFile
    @Environment(\.openWindow) private var openWindow

    func readPlist(from url: URL) throws -> [String: AnyHashable] {
        let fileContents = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: fileContents, format: nil)
        return plist as! [String: AnyHashable]
    }

    func openFile() {
        openWindow(id: "main")
        Task {
            guard let url = await chooseFile() else { return }
            do {
                let plist = try readPlist(from: url)
                appState = .plistOpened(PlistValue(plist))
            } catch {
                appState = .error(error)
            }
        }
    }

    var body: some Scene {
        Window("PlistViewerExample", id: "main") {
            #hotReloadable {
                switch appState {
                case .noFileOpened:
                    VStack {
                        Text("Please open a property list file (File → Open…).")
                        Button("Open File…") { openFile() }
                    }
                    .padding()
                case .error(let error):
                    VStack {
                        Text("Invalid property list file").font(.title)
                        Text("\(error)").fontDesign(.monospaced)
                    }
                    .padding()
                case .plistOpened(let plist):
                    ScrollView {
                        ValueView(plist)
                    }
                    .padding()
                }
            }
        }
        .defaultLaunchBehavior(.presented)
        .commands {
            CommandMenu("File") {
                Button("Open…") { openFile() }
            }
        }
    }
}

struct DictionaryView: View {
    let dictionary: [String: PlistValue]
    let nestingLevel: Int

    init(_ dictionary: [String: PlistValue], nestingLevel: Int = 0) {
        self.dictionary = dictionary
        self.nestingLevel = nestingLevel
    }

    var body: some View {
        let sorted = dictionary.sorted { $0.key < $1.key }
        List(sorted, id: \.key, selection: .constant(nil)) { key, value in
            HStack {
                VStack(alignment: .leading) {
                    HStack(spacing: 5) {
                        Text(key).font(.headline)
                        Text("(\(value.typeDescription))")
                    }
                    ValueView(value, nestingLevel: nestingLevel + 1)
                }
                Spacer()
            }
            Divider()
        }
        .padding(.leading, 20 * nestingLevel)
    }
}

struct ArrayView: View {
    let array: [PlistValue]
    let nestingLevel: Int

    init(_ array: [PlistValue], nestingLevel: Int = 0) {
        self.array = array
        self.nestingLevel = nestingLevel
    }

    var body: some View {
        List(array, id: \.self, selection: .constant(nil)) { value in
            ValueView(value, nestingLevel: nestingLevel + 1)
            Divider()
        }
        .padding(.leading, 30 * nestingLevel)
    }
}

struct ValueView: View {
    let value: PlistValue
    let nestingLevel: Int

    init(_ value: PlistValue, nestingLevel: Int = 0) {
        self.value = value
        self.nestingLevel = nestingLevel
    }

    var body: some View {
        Group {
            switch value {
            case .bool(let bool): Toggle("", isOn: .constant(bool))
            case .real(let double): TextField(value: .constant(double))
            case .integer(let int): TextField(value: .constant(int))

            case .string(let string): TextField(text: .constant(string))
            case .data(let data): TextEditor(text: .constant(data.base64EncodedString()))
            case .date(let date): DatePicker(selection: .constant(date)) {}

            case .array(let array): ArrayView(array, nestingLevel: nestingLevel)
            case .dictionary(let dictionary): DictionaryView(dictionary, nestingLevel: nestingLevel)
            }
        }
        .disabled()
        .toggleStyle(.switch)
    }
}

extension Binding {
    static func constant(_ value: Value) -> Self {
        Binding(get: { value }, set: { _ in })
    }
}
