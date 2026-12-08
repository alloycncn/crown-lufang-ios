import Foundation

/// 车机网页墙上的单个 CarPlay 图标。
///
/// 注意：参考 App（My Carplay）默认接收页是全屏视频镜像 + 触控透传，
/// CarPlay 桌面由 iOS 系统渲染，不下发图标墙。本模型仅用于可选的定制模式 B
/// （自绘图标墙），默认镜像模式不需要它。对齐依据见 code/REFERENCE_LAYOUT.md。
struct CarPlayAppIcon: Codable, Identifiable, Equatable {
    /// 系统 / 包名标识，如 "com.apple.Maps"
    let id: String
    /// 显示名
    var title: String
    /// 网格列，0 起
    var x: Double
    /// 网格行，0 起
    var y: Double
    /// 所在页
    var page: Int
}

/// 手机端拖排后的整屏布局。version 便于两端协议演进。
struct CarPlayLayout: Codable, Equatable {
    var version: Int
    var icons: [CarPlayAppIcon]
    var updatedAt: Date
}

extension CarPlayLayout {
    static let currentVersion = 1

    init(icons: [CarPlayAppIcon]) {
        self.version = Self.currentVersion
        self.icons = icons
        self.updatedAt = Date()
    }

    func jsonData() throws -> Data {
        try Self.encoder.encode(self)
    }

    func jsonString() throws -> String {
        let data = try jsonData()
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .secondsSince1970
        return e
    }()
}
