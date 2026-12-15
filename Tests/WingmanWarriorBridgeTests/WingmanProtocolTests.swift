import XCTest
@testable import WingmanProtocol

final class WingmanProtocolTests: XCTestCase {
    func testButtonPacketCanArriveAcrossReads() {
        var parser = WingmanPacketParser()
        XCTAssertNil(parser.append(0x90))
        XCTAssertNil(parser.append(0x00))
        XCTAssertNil(parser.append(0x00))
        XCTAssertEqual(parser.append(0x05), .buttons(0x05))
    }

    func testControlPacketDecodesThrottleHatAndSpinner() {
        var parser = WingmanPacketParser()
        let bytes: [UInt8] = [0xd0, 0x20, 0x07, 0x06]
        var result: WingmanPacket?
        for byte in bytes {
            result = parser.append(byte) ?? result
        }
        XCTAssertEqual(result, .controls(throttle: 32, hatX: 1, hatY: -1, spinner: 7))
    }

    func testAxisValuesMatchLinuxDriverRange() {
        var parser = WingmanPacketParser()
        let bytes: [UInt8] = [0xb8, 0x7f, 0x00]
        var result: WingmanPacket?
        for byte in bytes {
            result = parser.append(byte) ?? result
        }
        XCTAssertEqual(result, .axes(x: 64, y: 64))
    }

    func testNewHeaderDiscardsIncompletePacket() {
        var parser = WingmanPacketParser()
        XCTAssertNil(parser.append(0x90))
        XCTAssertNil(parser.append(0x00))
        XCTAssertNil(parser.append(0x90))
        XCTAssertNil(parser.append(0x00))
        XCTAssertNil(parser.append(0x00))
        XCTAssertEqual(parser.append(0x03), .buttons(0x03))
    }
}
