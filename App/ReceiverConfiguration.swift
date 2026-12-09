import Foundation

/// 手机端输出与接收配置。
///
/// 字段对齐参考 App（My Carplay / TDSCarKit）主页与设置页的实测控件，
/// 见 code/REFERENCE_LAYOUT.md 第 2、3 节；不对应参考包内未公开的私有接口。
enum ReceiverOutput: String, Codable, CaseIterable {
    case localCarPlay      // 本机 CarPlay（本机显示层）
    case browser           // 局域网浏览器接收页
    case carLife           // CarLife 车机
    case airPlay           // AirPlay（实验）
    case carLinkRelay      // CarLink 中继
    case ipadReceiver      // iPad / 另一台接收屏
}

enum VideoCodec: String, Codable, CaseIterable {
    case h264, h265, jpeg
}

enum BrowserPerformance: String, Codable, CaseIterable {
    case auto, quality, speed
}

enum SoundOutput: String, Codable, CaseIterable {
    case iphone            // 由 iPhone 输出
    case receiver          // 由接收画面的设备播放
    case wifi              // 随画面传输（Wi-Fi 伴音）
}

enum Orientation: String, Codable, CaseIterable {
    case portrait, landscapeLeft, landscapeRight, portraitUpsideDown
}

extension ReceiverOutput {
    /// 主页状态行 / 设置页展示用中文名。
    var title: String {
        switch self {
        case .localCarPlay: return "本机 CarPlay"
        case .browser:      return "浏览器"
        case .carLife:      return "CarLife"
        case .airPlay:      return "AirPlay"
        case .carLinkRelay: return "CarLink 中继"
        case .ipadReceiver: return "iPad 接收屏"
        }
    }
}

/// 输出分辨率档位。顺序即 resolutionIndex。
/// 车机端永远是全屏显示，低分辨率只是降低编码像素量、换取帧率，不改变铺满行为。
/// 车机物理屏是 1920×720（12.3 英寸，比例 2.667）；带系统栏时可用区只有 1908×672，
/// 那是被状态栏吃掉后的值，不是屏。所有档位都必须守 2.667 比例，否则全屏拉伸会变形。
enum ResolutionChoice: Int, Codable, CaseIterable {
    case auto = 0        // 自动：读车机上报的原生分辨率
    case native = 1      // 车机原生 1920×720（真全屏）
    case standard = 2    // 3/4 尺寸 1440×540
    case half = 3        // 半分辨率 960×360
    case compat = 4      // 兼容 640×240

    var title: String {
        switch self {
        case .auto:     return "自动适配"
        case .native:   return "原生 · 1920×720"
        case .standard: return "标准 · 1440×540"
        case .half:     return "半分辨率 · 960×360"
        case .compat:   return "兼容 · 640×240"
        }
    }

    /// 固定档位对应的宽高；auto 返回 nil，表示由车机上报值决定。
    var size: (width: Int, height: Int)? {
        switch self {
        case .auto:     return nil
        case .native:   return (1920, 720)
        case .standard: return (1440, 540)
        case .half:     return (960, 360)
        case .compat:   return (640, 240)
        }
    }

    /// 档位相对原生分辨率的像素占比，用于设置页提示码率需求。
    var pixelScaleText: String {
        switch self {
        case .auto:     return "跟车机"
        case .native:   return "100%"
        case .standard: return "56%"
        case .half:     return "25%"
        case .compat:   return "11%"
        }
    }
}

/// 一次 CarPlay 会话的输出规格与接收端配置。
struct ReceiverConfiguration: Codable, Equatable {
    /// 当前输出通道。
    var output: ReceiverOutput
    /// 分辨率档位（ResolutionChoice 的 rawValue）。
    var resolutionIndex: Int
    /// 目标帧率：0 表示自动（由车机端能力决定）；固定档 30 或 60。
    var fps: Int
    /// 视频编码。
    var codec: VideoCodec
    /// 浏览器解码性能档。
    var performance: BrowserPerformance
    /// 画面比例档位索引。
    var aspectRatioIndex: Int
    /// 屏幕方向。
    var orientation: Orientation
    /// 图标大小档位（小 / 较小 / 默认 / 大）。
    var iconSize: String
    /// 声音输出路由。
    var sound: SoundOutput
    /// 是否在网页上显示触摸点。
    var showTouches: Bool
    /// 浏览器音频是否开启。
    var audioEnabled: Bool
    /// 兼容信道（Wi-Fi 信道步进值）。
    var channel: Int

    /// HTTP 端口；HTTPS 端口留空表示未开启。
    var httpPort: Int?
    var httpsPort: Int?
    /// 自定义域名（DuckDNS 等），无则用本机 IP / sslip.io。
    var domain: String?

    static let `default` = ReceiverConfiguration(
        output: .browser,
        resolutionIndex: ResolutionChoice.auto.rawValue,
        fps: 30,
        codec: .h264,
        performance: .auto,
        aspectRatioIndex: 0,
        orientation: .landscapeLeft,
        iconSize: "default",
        sound: .receiver,
        showTouches: false,
        audioEnabled: true,
        channel: 36,
        httpPort: 9888,
        httpsPort: 9889,
        domain: nil
    )
}
