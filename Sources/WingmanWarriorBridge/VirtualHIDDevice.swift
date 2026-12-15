import Foundation
import WingmanProtocol
import VirtualHIDShim

final class VirtualHIDDevice {
    private var device: WWHIDDeviceRef?

    init() throws {
        let descriptor: [UInt8] = [
            0x05, 0x01,       // Generic Desktop
            0x09, 0x04,       // Joystick
            0xa1, 0x01,       // Application collection
            0x05, 0x09,       // Buttons
            0x19, 0x01, 0x29, 0x04,
            0x15, 0x00, 0x25, 0x01,
            0x75, 0x01, 0x95, 0x04,
            0x81, 0x02,
            0x75, 0x04, 0x95, 0x01,
            0x81, 0x03,       // Padding
            0x05, 0x01,
            0x09, 0x30,       // X
            0x09, 0x31,       // Y
            0x09, 0x32,       // Z (throttle)
            0x15, 0x81, 0x25, 0x7f,
            0x75, 0x08, 0x95, 0x03,
            0x81, 0x02,
            0x09, 0x37,       // Dial (relative spinner)
            0x16, 0x01, 0x80, 0x26, 0xff, 0x7f,
            0x75, 0x10, 0x95, 0x01,
            0x81, 0x06,
            0x09, 0x39,       // Hat switch
            0x15, 0x00, 0x25, 0x07,
            0x35, 0x00, 0x46, 0x3b, 0x01,
            0x65, 0x14, 0x75, 0x04, 0x95, 0x01,
            0x81, 0x42,
            0x75, 0x04, 0x95, 0x01, 0x81, 0x03,
            0xc0
        ]

        let properties: [String: Any] = [
            "ReportDescriptor": Data(descriptor),
            "VendorID": 0xffff,
            "ProductID": 0x0001,
            "Product": "WingMan Warrior Bridge",
            "Manufacturer": "WingMan Warrior Bridge",
            "Transport": "Virtual",
            "PrimaryUsagePage": 0x01,
            "PrimaryUsage": 0x04,
            "MaxInputReportSize": 7
        ]

        guard let created = ww_create_virtual_hid(properties as CFDictionary) else {
            throw BridgeError.hidUnavailable
        }
        device = created
        guard send(WingmanState()) else {
            throw BridgeError.hidReportFailed
        }
    }

    @discardableResult
    func send(_ state: WingmanState) -> Bool {
        guard let device else { return false }
        let x = Int8(state.x * 127 / 64)
        let y = Int8(state.y * 127 / 64)
        let throttle = Int8(state.throttle * 127 / 112)
        let delta = Int16(clamping: state.spinnerDelta)

        let hat: UInt8
        switch (state.hatX, state.hatY) {
        case (0, -1): hat = 0
        case (1, -1): hat = 1
        case (1, 0): hat = 2
        case (1, 1): hat = 3
        case (0, 1): hat = 4
        case (-1, 1): hat = 5
        case (-1, 0): hat = 6
        case (-1, -1): hat = 7
        default: hat = 8
        }

        let rawDelta = UInt16(bitPattern: delta)
        var report: [UInt8] = [
            state.buttons & 0x0f,
            UInt8(bitPattern: x),
            UInt8(bitPattern: y),
            UInt8(bitPattern: throttle),
            UInt8(rawDelta & 0xff),
            UInt8(rawDelta >> 8),
            hat
        ]
        let result = report.withUnsafeMutableBufferPointer { buffer in
            ww_send_hid_report(device, buffer.baseAddress!, buffer.count)
        }
        return result == 0
    }

    func stop() {
        if let device {
            ww_destroy_virtual_hid(device)
        }
        device = nil
    }
}

enum BridgeError: LocalizedError {
    case hidUnavailable
    case hidReportFailed
    case noSerialPort
    case serialSetup(String)
    case warriorHandshake

    var errorDescription: String? {
        switch self {
        case .hidUnavailable:
            return "macOS could not create the virtual HID joystick."
        case .hidReportFailed:
            return "macOS created the virtual joystick but rejected its input report."
        case .noSerialPort:
            return "Select a serial port before connecting."
        case .serialSetup(let detail):
            return "Serial port setup failed: \(detail)"
        case .warriorHandshake:
            return "The WingMan Warrior did not echo the *S initialization command."
        }
    }
}
