import Foundation
import Network
import ReplayKit
import VideoToolbox
import CoreMedia
import CoreVideo
import UIKit

/// iPhone 端推流服务端（真实链路）。
///
/// 链路：RPScreenRecorder（App 前台捕获）→ VideoToolbox H.264（Baseline, CBR, GOP 1s）
///       → Annex-B（关键帧前置 SPS/PPS）→ WebSocket 二进制帧 → 车机原生接收页。
/// 反向：车机 `touches` 文本帧 → 归一化坐标回调（iOS 不能跨 App 注入，只能 App 内响应/回显）。
///
/// 协议与车机端 NativeReceiverActivity 完全对齐：
///   - 车机连上先发 `{"type":"ready"}`，本端回 `hello` + `format`；
///   - 视频帧：首字节 1=关键帧 / 0=P 帧，其后为 Annex-B；
///   - 文本：ready / format / ping / keyframe / touches。
final class MirrorServer: NSObject {

    static let shared = MirrorServer()
    static let defaultPort: UInt16 = 8787

    /// 状态回调：(是否运行, 文案)
    var onState: ((Bool, String) -> Void)?
    /// 触摸回调：(归一化 x, 归一化 y, action: down/move/up)
    var onTouch: ((CGFloat, CGFloat, String) -> Void)?

    private(set) var isRunning = false
    private let queue = DispatchQueue(label: "crown.mirror.server")
    private var listener: NWListener?
    private var clients: [ObjectIdentifier: ClientLink] = [:]
    private var encoder: H264Encoder?
    private var sentFrames = 0
    private var videoW = 0
    private var videoH = 0

    private override init() { super.init() }

    // MARK: - 生命周期

    func start(port: UInt16 = MirrorServer.defaultPort) {
        queue.async { [weak self] in
            guard let self = self else { return }
            guard !self.isRunning else { return }

            do {
                let wsOptions = NWProtocolWebSocket.Options()
                wsOptions.autoReplyPing = true
                let params = NWParameters.tcp
                params.defaultProtocolStack.applicationProtocols.insert(wsOptions, at: 0)
                params.allowLocalEndpointReuse = true

                let listener = try NWListener(using: params, on: NWEndpoint.Port(rawValue: port) ?? 8787)
                listener.stateUpdateHandler = { [weak self] state in
                    guard let self = self else { return }
                    switch state {
                    case .ready:
                        self.isRunning = true
                        let ip = MirrorServer.localIPv4() ?? "0.0.0.0"
                        self.notify(true, "已启动，车机连 \(ip):\(port)")
                    case .failed(let err):
                        self.isRunning = false
                        self.notify(false, "监听失败：\(err.localizedDescription)")
                    case .cancelled:
                        self.isRunning = false
                    default:
                        break
                    }
                }
                listener.newConnectionHandler = { [weak self] conn in
                    self?.accept(conn)
                }
                listener.start(queue: self.queue)
                self.listener = listener
            } catch {
                self.onState?(false, "监听创建失败：\(error.localizedDescription)")
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self = self else { return }
            self.stopCapture()
            self.clients.values.forEach { $0.cancel() }
            self.clients.removeAll()
            self.encoder?.invalidate()
            self.encoder = nil
            self.listener?.cancel()
            self.listener = nil
            self.isRunning = false
            self.onState?(false, "已停止")
        }
    }

    func requestKeyFrame() {
        queue.async { self.encoder?.forceKeyFrame = true }
    }

    private func notify(_ running: Bool, _ text: String) {
        DispatchQueue.main.async { self.onState?(running, text) }
    }

    // MARK: - 连接

    private func accept(_ conn: NWConnection) {
        let link = ClientLink(conn: conn)
        clients[ObjectIdentifier(link)] = link
        conn.stateUpdateHandler = { [weak self, weak link] state in
            guard let self = self, let link = link else { return }
            switch state {
            case .ready:
                self.receiveLoop(link)
            case .failed, .cancelled:
                self.queue.async { self.clients.removeValue(forKey: ObjectIdentifier(link)) }
            default:
                break
            }
        }
        conn.start(queue: queue)
    }

    private func receiveLoop(_ link: ClientLink) {
        link.conn.receiveMessage { [weak self, weak link] data, context, _, error in
            guard let self = self, let link = link else { return }
            if let error = error {
                _ = error
                link.cancel()
                self.clients.removeValue(forKey: ObjectIdentifier(link))
                return
            }
            if let context = context,
               let meta = context.protocolMetadata(definition: NWProtocolWebSocket.definition)
                   as? NWProtocolWebSocket.Metadata,
               meta.opcode == .text,
               let data = data,
               let text = String(data: data, encoding: .utf8) {
                self.handleText(text, link: link)
            }
            self.receiveLoop(link)
        }
    }

    private func handleText(_ text: String, link: ClientLink) {
        let type = jsonField(text, "type") ?? ""
        switch type {
        case "ready":
            // 车机就绪：回 hello + format，并保证新连接先拿到 IDR
            send(link, text: "{\"type\":\"hello\",\"page\":\"v2\",\"perf\":\"speed\",\"showTouches\":true,\"audio\":false}")
            sendFormat(link)
            encoder?.forceKeyFrame = true
            startCaptureIfNeeded()
        case "keyframe":
            encoder?.forceKeyFrame = true
        case "ping":
            let t0 = jsonField(text, "t0") ?? "0"
            send(link, text: "{\"type\":\"pong\",\"t0\":\(t0),\"s\":\(Int(Date().timeIntervalSince1970 * 1000))}")
        case "touches":
            let action = jsonField(text, "action") ?? "down"
            let nx = CGFloat(Double(jsonField(text, "x") ?? "0") ?? 0)
            let ny = CGFloat(Double(jsonField(text, "y") ?? "0") ?? 0)
            DispatchQueue.main.async {
                self.onTouch?(min(max(nx, 0), 1), min(max(ny, 0), 1), action)
            }
        default:
            break
        }
    }

    private func sendFormat(_ link: ClientLink) {
        let w = videoW > 0 ? videoW : 720
        let h = videoH > 0 ? videoH : 1280
        send(link, text: "{\"type\":\"format\",\"page\":\"v2\",\"decoder\":\"native\",\"codec\":\"avc1.42E01E\",\"description\":\"\",\"width\":\(w),\"height\":\(h),\"fps\":30,\"name\":\"H.264\"}")
    }

    private func broadcastFormat() {
        let w = videoW > 0 ? videoW : 720
        let h = videoH > 0 ? videoH : 1280
        let text = "{\"type\":\"format\",\"page\":\"v2\",\"decoder\":\"native\",\"codec\":\"avc1.42E01E\",\"description\":\"\",\"width\":\(w),\"height\":\(h),\"fps\":30,\"name\":\"H.264\"}"
        clients.values.forEach { send($0, text: text) }
    }

    // MARK: - 采集 + 编码

    /// 单元测试里关掉采屏（模拟器没有 ReplayKit 能力）。
    var captureEnabled = true

    private func startCaptureIfNeeded() {
        guard captureEnabled else { return }
        let recorder = RPScreenRecorder.shared()
        guard !recorder.isRecording else { return }
        recorder.isMicrophoneEnabled = false

        recorder.startCapture { [weak self] sample, type, error in
            guard let self = self else { return }
            if let error = error {
                DispatchQueue.main.async {
                    self.onState?(false, "采集失败：\(error.localizedDescription)")
                }
                return
            }
            guard type == .video else { return }
            self.encode(sample)
        } completionHandler: { [weak self] error in
            DispatchQueue.main.async {
                guard let self = self else { return }
                if let error = error {
                    self.onState?(false, "启动采集失败：\(error.localizedDescription)")
                } else {
                    self.onState?(true, "采集中，等待车机画面")
                }
            }
        }
    }

    private func stopCapture() {
        let recorder = RPScreenRecorder.shared()
        guard recorder.isRecording else { return }
        recorder.stopCapture { _ in }
    }

    private func encode(_ sample: CMSampleBuffer) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sample) else { return }
        let w = CVPixelBufferGetWidth(pixelBuffer)
        let h = CVPixelBufferGetHeight(pixelBuffer)
        if w <= 0 || h <= 0 { return }

        if encoder == nil || encoder?.width != w || encoder?.height != h {
            encoder?.invalidate()
            let enc = H264Encoder()
            enc.onFrame = { [weak self] annexB, key in
                self?.broadcastVideo(annexB, key: key)
            }
            enc.configure(width: w, height: h, bitrate: 3_000_000, fps: 30)
            encoder = enc
            videoW = w
            videoH = h
            broadcastFormat()
        }
        let pts = CMSampleBufferGetPresentationTimeStamp(sample)
        encoder?.encode(pixelBuffer, pts: pts)
    }

    private func broadcastVideo(_ annexB: Data, key: Bool) {
        guard !annexB.isEmpty, !clients.isEmpty else { return }
        var payload = Data(capacity: annexB.count + 1)
        payload.append(key ? 1 : 0)
        payload.append(annexB)
        for link in clients.values {
            link.push(payload)
        }
        sentFrames += 1
        if sentFrames == 1 || sentFrames % 120 == 0 {
            NSLog("mirror: 发帧#\(sentFrames) key=\(key) bytes=\(payload.count) 客户端=\(clients.count)")
        }
    }

    // MARK: - 发送

    private func send(_ link: ClientLink, text: String) {
        guard let data = text.data(using: .utf8) else { return }
        link.sendText(data)
    }

    static func localIPv4() -> String? {
        var address: String?
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(ifaddr) }
        for ptr in sequence(first: first, next: { $0.pointee.ifa_next }) {
            guard let addr = ptr.pointee.ifa_addr else { continue }
            let family = addr.pointee.sa_family
            if family != UInt8(AF_INET) { continue }
            let name = String(cString: ptr.pointee.ifa_name)
            if name != "en0" && name != "pdp_ip0" { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            if getnameinfo(addr, socklen_t(addr.pointee.sa_len),
                           &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 {
                address = String(cString: host)
                if name == "en0" { break }
            }
        }
        return address
    }

    private func jsonField(_ json: String, _ key: String) -> String? {
        guard let range = json.range(of: "\"\(key)\"") else { return nil }
        let rest = json[range.upperBound...]
        guard let colon = rest.firstIndex(of: ":") else { return nil }
        var tail = rest[rest.index(after: colon)...]
        while let c = tail.first, c == " " || c == "\"" { tail = tail.dropFirst() }
        var out = ""
        for c in tail {
            if c == "\"" || c == "," || c == "}" || c == "]" || c == " " { break }
            out.append(c)
        }
        return out.isEmpty ? nil : out
    }
}

// MARK: - 单连接

/// 一个车机连接：文本走 WS text 帧，视频走 WS binary 帧；超过 1.5MB 未发完则丢帧防积压。
final class ClientLink {
    let conn: NWConnection
    private let lock = NSLock()
    private var pending = 0
    private let maxPending = 1_500_000

    init(conn: NWConnection) { self.conn = conn }

    func push(_ payload: Data) {
        lock.lock()
        if pending > maxPending { lock.unlock(); return }
        pending += payload.count
        lock.unlock()

        let meta = NWProtocolWebSocket.Metadata(opcode: .binary)
        let ctx = NWConnection.ContentContext(identifier: "video", metadata: [meta])
        conn.send(content: payload, contentContext: ctx, isComplete: true, completion: .contentProcessed { [weak self] _ in
            guard let self = self else { return }
            self.lock.lock(); self.pending -= payload.count; self.lock.unlock()
        })
    }

    func sendText(_ data: Data) {
        let meta = NWProtocolWebSocket.Metadata(opcode: .text)
        let ctx = NWConnection.ContentContext(identifier: "text", metadata: [meta])
        conn.send(content: data, contentContext: ctx, isComplete: true, completion: .contentProcessed { _ in })
    }

    func cancel() {
        lock.lock(); pending = 0; lock.unlock()
        conn.cancel()
    }
}

// MARK: - H.264 编码（VideoToolbox）

final class H264Encoder {
    private(set) var width = 0
    private(set) var height = 0
    private var session: VTCompressionSession?
    private var sps: Data?
    private var pps: Data?
    var forceKeyFrame = true
    var onFrame: ((Data, Bool) -> Void)?

    private static let callback: VTCompressionOutputCallback = { refcon, _, status, flags, sampleBuffer in
        guard status == noErr, let refcon = refcon, let sampleBuffer = sampleBuffer else { return }
        let enc = Unmanaged<H264Encoder>.fromOpaque(refcon).takeUnretainedValue()
        enc.handle(sampleBuffer, flags: flags)
    }

    func configure(width: Int, height: Int, bitrate: Int, fps: Int) {
        self.width = width & ~1
        self.height = height & ~1
        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any]
        ]
        var out: VTCompressionSession?
        let status = VTCompressionSessionCreate(
            allocator: kCFAllocatorDefault,
            width: Int32(self.width),
            height: Int32(self.height),
            codecType: kCMVideoCodecType_H264,
            encoderSpecification: nil,
            imageBufferAttributes: attrs as CFDictionary,
            compressedDataAllocator: nil,
            outputCallback: H264Encoder.callback,
            refcon: Unmanaged.passUnretained(self).toOpaque(),
            compressionSessionOut: &out)
        guard status == noErr, let session = out else { return }
        self.session = session

        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_RealTime, value: kCFBooleanTrue)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_ProfileLevel,
                             value: kVTProfileLevel_H264_Baseline_AutoLevel)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AllowFrameReordering, value: kCFBooleanFalse)
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_MaxKeyFrameInterval,
                             value: NSNumber(value: fps))
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_AverageBitRate,
                             value: NSNumber(value: bitrate))
        VTSessionSetProperty(session, key: kVTCompressionPropertyKey_DataRateLimits,
                             value: [NSNumber(value: bitrate / 8), NSNumber(value: 1)] as CFArray)
        VTCompressionSessionPrepareToEncodeFrames(session)
    }

    func encode(_ pixelBuffer: CVPixelBuffer, pts: CMTime) {
        guard let session = session else { return }
        var props: [String: Any] = [:]
        if forceKeyFrame {
            props[kVTEncodeFrameOptionKey_ForceKeyFrame as String] = true
            forceKeyFrame = false
        }
        VTCompressionSessionEncodeFrame(session, imageBuffer: pixelBuffer,
                                        presentationTimeStamp: pts, duration: .invalid,
                                        frameProperties: props as CFDictionary,
                                        sourceFrameRefcon: nil, infoFlagsOut: nil)
    }

    func invalidate() {
        if let session = session { VTCompressionSessionInvalidate(session) }
        session = nil
    }

    private func handle(_ sampleBuffer: CMSampleBuffer, flags: VTEncodeInfoFlags) {
        guard !flags.contains(.frameDropped) else { return }
        var key = false
        if let arr = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[CFString: Any]],
           let first = arr.first {
            key = first[kCMSampleAttachmentKey_NotSync] == nil
        }

        if key, sps == nil || pps == nil {
            if let fmt = CMSampleBufferGetFormatDescription(sampleBuffer) {
                readParameterSets(fmt)
            }
        }
        guard let annex = Self.annexB(from: sampleBuffer) else { return }
        var out = Data()
        if key, let sps = sps, let pps = pps {
            out.append(contentsOf: [0, 0, 0, 1]); out.append(sps)
            out.append(contentsOf: [0, 0, 0, 1]); out.append(pps)
        }
        out.append(annex)
        onFrame?(out, key)
    }

    private func readParameterSets(_ fmt: CMFormatDescription) {
        var count = 0
        guard CMVideoFormatDescriptionGetH264ParameterSetAtIndex(fmt, parameterSetIndex: 0,
                parameterSetPointerOut: nil, parameterSetSizeOut: nil,
                parameterSetCountOut: &count, nalUnitHeaderLengthOut: nil) == noErr, count >= 2 else { return }
        var ptr0: UnsafePointer<UInt8>?; var len0 = 0
        if CMVideoFormatDescriptionGetH264ParameterSetAtIndex(fmt, parameterSetIndex: 0,
                parameterSetPointerOut: &ptr0, parameterSetSizeOut: &len0,
                parameterSetCountOut: nil, nalUnitHeaderLengthOut: nil) == noErr, let p0 = ptr0 {
            sps = Data(bytes: p0, count: len0)
        }
        var ptr1: UnsafePointer<UInt8>?; var len1 = 0
        if CMVideoFormatDescriptionGetH264ParameterSetAtIndex(fmt, parameterSetIndex: 1,
                parameterSetPointerOut: &ptr1, parameterSetSizeOut: &len1,
                parameterSetCountOut: nil, nalUnitHeaderLengthOut: nil) == noErr, let p1 = ptr1 {
            pps = Data(bytes: p1, count: len1)
        }
    }

    /// AVCC（4 字节长度前缀）→ Annex-B（00 00 00 01）
    static func annexB(from sampleBuffer: CMSampleBuffer) -> Data? {
        guard let block = CMSampleBufferGetDataBuffer(sampleBuffer) else { return nil }
        var total = 0
        var ptr: UnsafeMutablePointer<Int8>?
        guard CMBlockBufferGetDataPointer(block, atOffset: 0, lengthAtOffsetOut: nil,
                                          totalLengthOut: &total, dataPointerOut: &ptr) == noErr,
              let base = ptr, total > 4 else { return nil }

        var out = Data()
        var offset = 0
        while offset + 4 <= total {
            var length: UInt32 = 0
            memcpy(&length, base + offset, 4)
            let n = Int(CFSwapInt32BigToHost(length))
            offset += 4
            guard n > 0, offset + n <= total else { break }
            out.append(contentsOf: [0, 0, 0, 1])
            out.append(Data(bytes: UnsafeRawPointer(base + offset), count: n))
            offset += n
        }
        return out.isEmpty ? nil : out
    }
}
