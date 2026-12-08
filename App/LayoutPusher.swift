import Foundation

/// 布局下发通道：复用手机端既有局域网会话，不在本期新开裸 socket。
protocol LayoutTransport {
    /// 把布局推给已连接的车机接收端；completion 在主线程回调。
    func send(layout: CarPlayLayout, completion: @escaping (Result<Void, Error>) -> Void)
}

/// 一键推送入口：先在手机端完成拖排，点“推送到车机”时保存布局并下发。
final class LayoutPusher {
    private let transport: LayoutTransport

    init(transport: LayoutTransport) {
        self.transport = transport
    }

    func push(layout: CarPlayLayout, completion: @escaping (Result<Void, Error>) -> Void) {
        transport.send(layout: layout, completion: completion)
    }
}

/// 经既有 WebSocket 会话下发的封装。
/// 接入点：CarWithin 的 MediaSockets / VideoOutputServer，复用其连接与编解码上下文；
/// 消息信封与网页端约定见 code/PROTOCOL.md。
struct WebSocketLayoutTransport: LayoutTransport {
    /// 往既有会话写一条 JSON 消息；由调用方绑定到现有 socket 发送方法。
    let writeMessage: ([String: Any]) -> Void

    func send(layout: CarPlayLayout, completion: @escaping (Result<Void, Error>) -> Void) {
        guard let data = try? layout.jsonData(),
              let raw = try? JSONSerialization.jsonObject(with: data) else {
            completion(.failure(LayoutError.encodeFailed))
            return
        }
        writeMessage(["op": "layout", "payload": raw])
        completion(.success(()))
    }
}

enum LayoutError: Error {
    case encodeFailed
    case noReceiver
}
