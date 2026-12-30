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

struct PlistValue: Hashable, Identifiable {
    let id = UUID()
    var kind: Kind

    enum Kind: Hashable {
        case string(String)
        case bool(Bool)
        case real(Double)
        case integer(Int)
        case data(Data)
        case date(Date)
        case array([PlistValue])
        case dictionary([String: PlistValue])
    }

    init(_ rawPlist: AnyHashable) {
        switch rawPlist {
            case let value as NSNumber where value === kCFBooleanTrue || value === kCFBooleanFalse:
                self.kind = .bool(value.boolValue)
            case let value as NSNumber where String(cString: value.objCType) == "d":
                self.kind = .real(value.doubleValue)
            case let value as NSNumber:
                self.kind = .integer(value.intValue)
            case let value as String: self.kind = .string(value)
            case let value as Date: self.kind = .date(value)
            case let value as Data: self.kind = .data(value)
            case let value as [AnyHashable]:
                self.kind = .array(value.map(PlistValue.init))
            case let value as [String: AnyHashable]:
                self.kind = .dictionary(value.mapValues(PlistValue.init))
            default:
                fatalError("unsupported plist value type \(type(of: rawPlist))")
        }
    }

    var typeDescription: String {
        switch self.kind {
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
                appState = .plistOpened(url, PlistValue(plist))
            } catch {
                appState = .error(error)
            }
        }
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
                    case .plistOpened(_, let plist):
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
    init(_ dictionary: [String: PlistValue]) {
        self.dictionary = dictionary
    }

    var body: some View {
        let sorted = dictionary.sorted { $0.key < $1.key }
        VStack {
            ForEach(sorted, id: \.key) { key, value in
                HStack(alignment: .center) {
                    VStack(alignment: .leading) {
                        Text(key).font(.headline)
                        LabeledValueView(value)
                    }
                    Spacer()
                }
                if value.id != sorted.last?.value.id {
                    Divider()
                }
            }
        }
    }
}

struct ArrayView: View {
    let array: [PlistValue]
    init(_ array: [PlistValue]) {
        self.array = array
    }

    var body: some View {
        VStack {
            ForEach(array, id: \.id) { value in
                LabeledValueView(value)
                if value.id != array.last?.id {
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

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            HStack {
                Text("[\(value.typeDescription)]")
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
            switch value.kind {
                case .bool(let bool): Toggle("", isOn: .constant(bool)).labelsHidden()
                case .real(let double): TextField(value: .constant(double))
                case .integer(let int): TextField(value: .constant(int))
                case .string(let string):
                    TextField(text: .constant(string))
                case .data(let data):
                    TextEditor(text: .constant(data.base64EncodedString()))
                        .fontDesign(.monospaced)
                case .date(let date):
                    DatePicker(selection: .constant(date)) {}
                case .array(let array): ArrayView(array)
                case .dictionary(let dictionary): DictionaryView(dictionary)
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
