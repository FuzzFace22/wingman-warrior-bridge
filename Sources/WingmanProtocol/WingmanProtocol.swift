// SPDX-License-Identifier: GPL-2.0-or-later
import Foundation

public struct WingmanState: Equatable {
    public var x = 0
    public var y = 0
    public var throttle = 0
    public var buttons: UInt8 = 0
    public var hatX = 0
    public var hatY = 0
    public var spinnerPosition = 0
    public var spinnerDelta = 0

    public init() {}
}

public enum WingmanPacket: Equatable {
    case buttons(UInt8)
    case axes(x: Int, y: Int)
    case controls(throttle: Int, hatX: Int, hatY: Int, spinner: Int)

    public func applying(to state: inout WingmanState) {
        state.spinnerDelta = 0
        switch self {
        case .buttons(let buttons):
            state.buttons = buttons
        case .axes(let x, let y):
            state.x = x
            state.y = y
        case .controls(let throttle, let hatX, let hatY, let spinner):
            state.throttle = throttle
            state.hatX = hatX
            state.hatY = hatY
            state.spinnerDelta = spinner
            state.spinnerPosition += spinner
        }
    }
}

public struct WingmanPacketParser {
    private static let packetLengths = [0, 4, 12, 3, 4, 4, 0, 0]
    private var packet: [UInt8] = []
    private var expectedLength = 0

    public init() {}

    public mutating func append(_ byte: UInt8) -> WingmanPacket? {
        if byte & 0x80 != 0 {
            packet.removeAll(keepingCapacity: true)
            let type = Int((byte >> 4) & 0x07)
            expectedLength = Self.packetLengths[type]
            guard expectedLength > 0 else { return nil }
            packet.append(byte)
        } else if expectedLength > 0 {
            packet.append(byte)
        } else {
            return nil
        }

        guard packet.count == expectedLength else { return nil }
        defer {
            packet.removeAll(keepingCapacity: true)
            expectedLength = 0
        }

        switch (packet[0] >> 4) & 0x07 {
        case 1:
            return .buttons(packet[3] & 0x0f)
        case 3:
            let header = Int(packet[0])
            let x = ((header & 0x08) << 5) - (Int(packet[2]) | ((header & 0x04) << 5))
            let y = (Int(packet[1]) | ((header & 0x01) << 7)) - ((header & 0x02) << 7)
            return .axes(x: min(64, max(-64, x)), y: min(64, max(-64, y)))
        case 5:
            let header = Int(packet[0])
            let throttle = (Int(packet[1]) | ((header & 0x01) << 7)) - ((header & 0x02) << 7)
            let hatX = (packet[3] & 0x02 == 0 ? 0 : 1) - (packet[3] & 0x01 == 0 ? 0 : 1)
            let hatY = (packet[3] & 0x08 == 0 ? 0 : 1) - (packet[3] & 0x04 == 0 ? 0 : 1)
            let spinner = (Int(packet[2]) | ((header & 0x04) << 5)) - ((header & 0x08) << 5)
            return .controls(
                throttle: min(112, max(-112, throttle)),
                hatX: hatX,
                hatY: hatY,
                spinner: spinner
            )
        default:
            return nil
        }
    }
}
