import AppKit
import SwiftUI
import WingmanProtocol

struct MainView: View {
    @ObservedObject var model: BridgeModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: model.isConnected ? "gamecontroller.fill" : "gamecontroller")
                    .font(.system(size: 28))
                    .foregroundStyle(model.isConnected ? .green : .secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text("WingMan Warrior Bridge").font(.title2.weight(.semibold))
                    Text(model.status).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button(model.isConnected ? "Disconnect" : (model.isConnecting ? "Connecting…" : "Connect")) {
                    model.isConnected ? model.disconnect() : model.connect()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(model.isConnecting || (!model.isConnected && model.selectedPort.isEmpty))
            }

            HStack {
                Text("Serial port")
                Picker("Serial port", selection: $model.selectedPort) {
                    ForEach(model.ports, id: \.self) { Text($0).tag($0) }
                }
                .labelsHidden()
                .frame(maxWidth: 340)
                .disabled(model.isConnected)
                if model.ports.isEmpty {
                    Text("No serial devices found")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Button {
                    model.refreshPorts()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh serial ports")
                .disabled(model.isConnected)
                Spacer()
                Button("Test Panel") { model.showTestPanel.toggle() }
                    .popover(isPresented: $model.showTestPanel, arrowEdge: .bottom) {
                        TestPanel(state: model.state)
                            .frame(
                                width: min(320, max(1, (NSScreen.main?.visibleFrame.width ?? 1280) / 2 - 32)),
                                height: min(190, max(1, (NSScreen.main?.visibleFrame.height ?? 800) / 2 - 32))
                            )
                            .padding(8)
                    }
            }

            Divider()
            HStack(spacing: 12) {
                Label("Joystick X/Y", systemImage: "move.3d")
                Text("X \(model.state.x)   Y \(model.state.y)")
                Spacer()
                Label("Spinner", systemImage: "rotate.right")
                Text("\(model.state.spinnerPosition)")
            }
            .font(.callout.monospacedDigit())
            Text("The virtual joystick is presented to macOS as a standard HID game controller. Configure per-game bindings in MAME.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: model.refreshPorts)
    }
}

private struct TestPanel: View {
    let state: WingmanState

    var body: some View {
        HStack(spacing: 18) {
            JoystickIndicator(state: state)
            ControlReadout(state: state)
            Spacer(minLength: 0)
        }
        .padding(10)
    }
}

private struct ControlReadout: View {
    let state: WingmanState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Controls").font(.headline)
            HStack(spacing: 6) {
                ForEach(0..<4) { index in
                    Text("B\(index + 1)")
                        .font(.caption2.weight(.bold))
                        .frame(width: 30, height: 26)
                        .background(buttonColor(for: index))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
            }
            Text("Hat: \(hatName)")
                .font(.caption.monospaced())
            Text("Spinner: \(state.spinnerDelta > 0 ? "+" : "")\(state.spinnerDelta)")
                .font(.caption.monospaced())
            VStack(alignment: .leading, spacing: 3) {
                Text("Throttle")
                    .font(.caption2)
                ProgressView(value: Double(state.throttle + 112), total: 224)
                    .frame(width: 120)
            }
            .padding(.top, 2)
        }
    }

    private func buttonColor(for index: Int) -> Color {
        state.buttons & (1 << index) != 0 ? .green : .gray.opacity(0.25)
    }

    private var hatName: String {
        switch (state.hatX, state.hatY) {
        case (0, -1): return "Up"
        case (1, -1): return "Up-right"
        case (1, 0): return "Right"
        case (1, 1): return "Down-right"
        case (0, 1): return "Down"
        case (-1, 1): return "Down-left"
        case (-1, 0): return "Left"
        case (-1, -1): return "Up-left"
        default: return "Centered"
        }
    }
}

private struct JoystickIndicator: View {
    let state: WingmanState

    var body: some View {
        VStack(spacing: 8) {
            Text("Joystick").font(.headline)
            GeometryReader { geometry in
                let size = min(geometry.size.width, geometry.size.height)
                ZStack {
                    Circle().fill(Color(nsColor: .controlBackgroundColor))
                    Circle().stroke(.secondary.opacity(0.5), lineWidth: 1)
                    Path { path in
                        path.move(to: CGPoint(x: size / 2, y: 0))
                        path.addLine(to: CGPoint(x: size / 2, y: size))
                        path.move(to: CGPoint(x: 0, y: size / 2))
                        path.addLine(to: CGPoint(x: size, y: size / 2))
                    }
                    .stroke(.secondary.opacity(0.35), lineWidth: 1)
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 14, height: 14)
                        .position(
                            x: size / 2 + CGFloat(state.x) / 64 * (size * 0.4),
                            y: size / 2 - CGFloat(state.y) / 64 * (size * 0.4)
                        )
                }
                .frame(width: size, height: size)
            }
            .frame(width: 112, height: 112)
        }
    }
}
