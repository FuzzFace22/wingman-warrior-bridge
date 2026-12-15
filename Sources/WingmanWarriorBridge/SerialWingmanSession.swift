import Darwin
import Foundation
import WingmanProtocol

enum SerialPorts {
    static func available() -> [String] {
        guard let entries = try? FileManager.default.contentsOfDirectory(atPath: "/dev") else {
            return []
        }
        return entries
            .filter { $0.hasPrefix("cu.") }
            .map { "/dev/\($0)" }
            .sorted()
    }
}

final class SerialWingmanSession {
    private let queue = DispatchQueue(label: "WingmanWarriorBridge.serial", qos: .userInteractive)
    private let hid: VirtualHIDDevice
    private var descriptor: Int32 = -1
    private var source: DispatchSourceRead?
    private var parser = WingmanPacketParser()
    private var state = WingmanState()
    private let onState: (WingmanState) -> Void
    private let onStatus: (String) -> Void

    init(hid: VirtualHIDDevice, onState: @escaping (WingmanState) -> Void, onStatus: @escaping (String) -> Void) {
        self.hid = hid
        self.onState = onState
        self.onStatus = onStatus
    }

    func connect(to path: String) {
        queue.async { [weak self] in
            guard let self else { return }
            do {
                try self.openAndInitialize(path)
                self.onStatus("Connected — WingMan Warrior")
                self.beginReading()
            } catch {
                self.closePort()
                self.hid.stop()
                self.onStatus(error.localizedDescription)
            }
        }
    }

    func disconnect() {
        queue.async { [self] in
            self.source?.cancel()
            self.source = nil
            self.closePort()
            self.hid.stop()
            self.onStatus("Disconnected")
        }
    }

    private func openAndInitialize(_ path: String) throws {
        descriptor = open(path, O_RDWR | O_NOCTTY | O_NONBLOCK)
        guard descriptor >= 0 else {
            throw BridgeError.serialSetup(String(cString: strerror(errno)))
        }

        do {
            try configure(baud: speed_t(B1200), characterSize: tcflag_t(CS7), stopBits: true)
            _ = tcflush(descriptor, TCIFLUSH)
            for byte in Array("*S".utf8) {
                let written = withUnsafeBytes(of: byte) { bytes in
                    write(descriptor, bytes.baseAddress, bytes.count)
                }
                guard written == 1 else {
                    throw BridgeError.serialSetup(String(cString: strerror(errno)))
                }
                var response: UInt8 = 0
                var pollDescriptor = pollfd(fd: descriptor, events: Int16(POLLIN), revents: 0)
                let ready = poll(&pollDescriptor, 1, 1000)
                guard ready > 0, read(descriptor, &response, 1) == 1, response == byte else {
                    throw BridgeError.warriorHandshake
                }
            }
            try configure(baud: speed_t(B4800), characterSize: tcflag_t(CS8), stopBits: false)
        } catch {
            closePort()
            throw error
        }
    }

    private func configure(baud: speed_t, characterSize: tcflag_t, stopBits: Bool) throws {
        var settings = termios()
        guard tcgetattr(descriptor, &settings) == 0 else {
            throw BridgeError.serialSetup(String(cString: strerror(errno)))
        }
        cfmakeraw(&settings)
        settings.c_cflag = tcflag_t(CREAD | CLOCAL | HUPCL) | characterSize
        if stopBits {
            settings.c_cflag |= tcflag_t(CSTOPB)
        }
        settings.c_iflag = tcflag_t(IGNBRK | IGNPAR)
        settings.c_oflag = 0
        settings.c_lflag = 0
        guard cfsetispeed(&settings, baud) == 0,
              cfsetospeed(&settings, baud) == 0,
              tcsetattr(descriptor, TCSANOW, &settings) == 0 else {
            throw BridgeError.serialSetup(String(cString: strerror(errno)))
        }
    }

    private func beginReading() {
        let readSource = DispatchSource.makeReadSource(fileDescriptor: descriptor, queue: queue)
        readSource.setEventHandler { [weak self] in self?.readAvailable() }
        source = readSource
        readSource.resume()
    }

    private func readAvailable() {
        while true {
            var bytes = [UInt8](repeating: 0, count: 64)
            let count = bytes.withUnsafeMutableBytes { buffer in
                read(descriptor, buffer.baseAddress, buffer.count)
            }
            if count > 0 {
                for byte in bytes.prefix(count) {
                    guard let packet = parser.append(byte) else { continue }
                    packet.applying(to: &state)
                    guard hid.send(state) else {
                        source?.cancel()
                        source = nil
                        closePort()
                        hid.stop()
                        onStatus(BridgeError.hidReportFailed.localizedDescription)
                        return
                    }
                    onState(state)
                }
            } else if count < 0 && errno == EINTR {
                continue
            } else if count < 0 && (errno == EAGAIN || errno == EWOULDBLOCK) {
                break
            } else {
                let message = count == 0
                    ? "The serial device disconnected."
                    : "Serial read failed: \(String(cString: strerror(errno)))"
                source?.cancel()
                source = nil
                closePort()
                hid.stop()
                onStatus(message)
                return
            }
        }
    }

    private func closePort() {
        if descriptor >= 0 {
            _ = close(descriptor)
            descriptor = -1
        }
    }
}
