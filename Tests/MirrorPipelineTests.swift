import XCTest
import CoreVideo
import VideoToolbox
@testable import CrownLufang

/// 协议层 + 编码层的真跑验证（模拟器上可执行，不依赖 ReplayKit）。
/// ReplayKit 采屏只能在真机，这里只验"车机连得上、报文对、编得出 Annex-B"。
final class MirrorPipelineTests: XCTestCase {

    override func setUp() {
        super.setUp()
        // 模拟器没有 ReplayKit 采屏能力，测试只验协议与编码
        MirrorServer.shared.captureEnabled = false
    }

    // MARK: - WS 服务端：握手 + hello/format

    func testWebSocketReadyHandshake() throws {
        let server = MirrorServer.shared
        let port: UInt16 = 18787
        let gotHello = expectation(description: "收到 hello")
        let gotFormat = expectation(description: "收到 format")

        server.onState = { _, text in NSLog("test server state: \(text)") }
        server.start(port: port)
        Thread.sleep(forTimeInterval: 1.2)

        let task = URLSession.shared.webSocketTask(with: URL(string: "ws://127.0.0.1:\(port)")!)
        task.resume()

        var text = ""
        func readLoop() {
            task.receive { result in
                switch result {
                case .success(let message):
                    if case .string(let s) = message {
                        text += s + "\n"
                        if s.contains("\"type\":\"hello\"") { gotHello.fulfill() }
                        if s.contains("\"type\":\"format\"") { gotFormat.fulfill() }
                    }
                    readLoop()
                case .failure(let error):
                    NSLog("test ws error: \(error.localizedDescription)")
                }
            }
        }
        readLoop()

        Thread.sleep(forTimeInterval: 0.4)
        task.send(.string("{\"type\":\"ready\"}")) { error in
            if let error = error { NSLog("test send error: \(error.localizedDescription)") }
        }

        wait(for: [gotHello, gotFormat], timeout: 15)
        XCTAssertTrue(text.contains("avc1.42E01E"), "format 必须报 H.264 Baseline，实际：\(text)")
        task.cancel(with: .goingAway, reason: nil)
        server.stop()
    }

    // MARK: - touches 解析

    func testTouchParsing() {
        let server = MirrorServer.shared
        let got = expectation(description: "解析出触摸")
        var seenAction = ""
        var seenX: CGFloat = -1
        var seenY: CGFloat = -1

        server.onTouch = { x, y, action in
            seenAction = action
            seenX = x
            seenY = y
            got.fulfill()
        }

        server.start(port: 18788)
        Thread.sleep(forTimeInterval: 1.2)

        let task = URLSession.shared.webSocketTask(with: URL(string: "ws://127.0.0.1:18788")!)
        task.resume()
        Thread.sleep(forTimeInterval: 0.8)
        task.send(.string("{\"type\":\"touches\",\"action\":\"down\",\"points\":[{\"id\":1,\"x\":0.7813,\"y\":0.8477}]}")) { _ in }

        wait(for: [got], timeout: 12)
        XCTAssertEqual(seenAction, "down")
        XCTAssertEqual(Double(seenX), 0.7813, accuracy: 0.0001)
        XCTAssertEqual(Double(seenY), 0.8477, accuracy: 0.0001)
        task.cancel(with: .goingAway, reason: nil)
        server.stop()
    }

    // MARK: - H.264 编码出 Annex-B

    func testEncoderEmitsAnnexBWithKeyFrame() {
        let enc = H264Encoder()
        let got = expectation(description: "编出首帧")
        var firstFrame: Data?
        var firstKey = false

        enc.onFrame = { data, key in
            if firstFrame == nil {
                firstFrame = data
                firstKey = key
                got.fulfill()
            }
        }
        enc.configure(width: 320, height: 240, bitrate: 800_000, fps: 30)

        guard let pb = Self.makePixelBuffer(width: 320, height: 240) else {
            XCTFail("造 CVPixelBuffer 失败")
            return
        }
        enc.encode(pb, pts: CMTime(value: 1, timescale: 30))

        wait(for: [got], timeout: 20)
        guard let data = firstFrame else {
            XCTFail("没有产出帧")
            return
        }
        XCTAssertTrue(firstKey, "首帧必须是关键帧")
        let head = [UInt8](data.prefix(4))
        XCTAssertEqual(head, [0, 0, 0, 1], "Annex-B 必须 4 字节起始码，实际 \(head)")
        XCTAssertGreaterThan(data.count, 20, "帧太小：\(data.count)B")
        NSLog("test encoder frame: \(data.count)B key=\(firstKey)")
        enc.invalidate()
    }

    private static func makePixelBuffer(width: Int, height: Int) -> CVPixelBuffer? {
        var pb: CVPixelBuffer?
        let attrs: [String: Any] = [
            kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]
        ]
        CVPixelBufferCreate(kCFAllocatorDefault, width, height,
                            kCVPixelFormatType_32BGRA, attrs as CFDictionary, &pb)
        guard let buffer = pb else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        if let base = CVPixelBufferGetBaseAddress(buffer) {
            let bytes = CVPixelBufferGetBytesPerRow(buffer) * height
            memset(base, 0x40, bytes)
        }
        return buffer
    }
}
