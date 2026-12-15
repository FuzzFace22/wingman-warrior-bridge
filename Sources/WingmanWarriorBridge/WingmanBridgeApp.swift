import SwiftUI
import WingmanProtocol

@main
struct WingmanBridgeApp: App {
    @StateObject private var model = BridgeModel()

    var body: some Scene {
        WindowGroup {
            MainView(model: model)
                .frame(minWidth: 520, minHeight: 300)
        }
        .commands {
            BridgeCommands(model: model)
        }
    }
}

@MainActor
final class BridgeModel: ObservableObject {
    @Published var ports = SerialPorts.available()
    @Published var selectedPort = ""
    @Published var state = WingmanState()
    @Published var status = "Not connected"
    @Published var isConnected = false
    @Published var isConnecting = false
    @Published var showTestPanel = false

    private var session: SerialWingmanSession?

    init() {
        selectedPort = ports.first(where: { $0.localizedCaseInsensitiveContains("pl2303") || $0.localizedCaseInsensitiveContains("usbserial") })
            ?? ports.first
            ?? ""
    }

    func refreshPorts() {
        ports = SerialPorts.available()
        if !ports.contains(selectedPort) {
            selectedPort = ports.first ?? ""
        }
    }

    func connect() {
        guard !isConnected && !isConnecting else { return }
        guard !selectedPort.isEmpty else {
            status = BridgeError.noSerialPort.localizedDescription
            return
        }
        isConnecting = true
        do {
            let hid = try VirtualHIDDevice()
            let newSession = SerialWingmanSession(
                hid: hid,
                onState: { [weak self] state in
                    DispatchQueue.main.async { self?.state = state }
                },
                onStatus: { [weak self] status in
                    DispatchQueue.main.async {
                        self?.status = status
                        self?.isConnected = status.hasPrefix("Connected")
                        self?.isConnecting = false
                    }
                }
            )
            session = newSession
            status = "Initializing serial connection…"
            newSession.connect(to: selectedPort)
        } catch {
            status = error.localizedDescription
            isConnecting = false
        }
    }

    func disconnect() {
        session?.disconnect()
        session = nil
        isConnected = false
        isConnecting = false
    }
}

struct BridgeCommands: Commands {
    @ObservedObject var model: BridgeModel

    var body: some Commands {
        CommandMenu("Device") {
            Toggle("Show Test Panel", isOn: $model.showTestPanel)
            Divider()
            Button("Refresh Serial Ports", action: model.refreshPorts)
            Button(model.isConnected ? "Disconnect" : "Connect", action: {
                model.isConnected ? model.disconnect() : model.connect()
            })
            .disabled(!model.isConnected && model.selectedPort.isEmpty)
        }
    }
}
