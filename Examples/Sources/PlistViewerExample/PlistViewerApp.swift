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
        print(
            "\(#function): initializing PlistValue with type: \(type(of: plist)), raw value: \(plist)"
        )
        self = switch plist {
            // An `NSNumber` created with a `Bool` value will have an `objCType` of `"c"`
            // (corresponding to a C `signed char`).
            //
            // Issues with other possible checks:
            // - `let bool as Bool` will also match integer/float values of 1 or 0.
            // - Checking against `kCFBooleanTrue` or `kCFBooleanFalse` doesn't work on Windows
            //   since CoreFoundation isn't available on that platform.
            // - Checking `type(of: bool) == type(of: NSNumber(value: true))` doesn't work on
            //   Windows for some unknown reason.
            case let bool as NSNumber where String(cString: bool.objCType) == "c":
                .bool(Bool(truncating: bool))
            // An `NSNumber` created with a `Double` value will have an `objCType` of `"d"`.
            //
            // Issues with other possible checks:
            // - `let float as Double` will also match integer values.
            // - Calling `CFNumberIsFloatType` doesn't work on Windows since CoreFoundation isn't
            //   available on that platform.
            case let float as NSNumber where ["d", "f"].contains(String(cString: float.objCType)):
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
                fatalError(
                    "unsupported plist value type \(type(of: plist)) (value: \(String(reflecting: plist)))"
                )
        }
        print("\(#function): successfully initialized to \(self)")
    }
}

@main
@HotReloadable
struct PlistViewerApp: App {
    @State private var appState: AppState = .noFileOpened

    @Environment(\.chooseFile) private var chooseFile
    @Environment(\.openWindow) private var openWindow

    func readPlist(from url: URL) throws -> PlistValue {
        print("\(#function): reading plist from \(url)...")
        let data = try Data(contentsOf: url)
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        print("\(#function): read successfully, initializing PlistValue...")
        defer { print("\(#function): PlistValue initialized successfully") }
        return PlistValue(plist)
    }

    func openFile() async {
        print("\(#function): waiting for the user to choose a file...")
        guard let url = await chooseFile() else { return }
        print("\(#function): file read successfully")
        do {
            let plist = try readPlist(from: url)
            appState = .plistOpened(url, plist)
        } catch {
            print("\(#function): error occured while reading plist: \(error)")
            appState = .error(error)
        }
        print("\(#function): (re)opening main window...")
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
                        VStack {
                            Text("Please open a property list file (File → Open…).")
                            Button("Open File…") {
                                Task { await openFile() }
                            }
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
                            ValueView(plist).padding()
                        }
                }
            }
            .onDisappear {
                appState = .noFileOpened
            }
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
