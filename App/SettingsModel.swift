import Foundation

/// 主页连接卡片（对齐参考包主页二进制属性名，见 REFERENCE_LAYOUT.md 第 2 节）。
enum HomeCard: String, Codable, CaseIterable, Identifiable {
    case browser      // 浏览器接收页：地址、观看人数、复制、HTTPS 证书行
    case carLife      // CarLife 连接：车机 IP、状态
    case airPlay      // AirPlay 连接（实验）：设备选择、重试、状态
    case carLinkRelay // CarLink 中继：中继 IPv4、状态
    case ipadReceiver // iPad / 另一台接收屏：接收端选择

    var id: String { rawValue }

    var title: String {
        switch self {
        case .browser:      return "浏览器接收页"
        case .carLife:      return "CarLife 连接"
        case .airPlay:      return "AirPlay 连接（实验）"
        case .carLinkRelay: return "CarLink 中继"
        case .ipadReceiver: return "iPad 接收屏"
        }
    }
}

/// 设置行控件类型。
enum SettingRowKind: String, Codable {
    case `switch`      // 开关
    case picker        // 单选下拉
    case textField     // 文本输入
    case button        // 动作按钮
    case info          // 只读信息行
    case stepper       // 数值步进
}

/// 设置页一行。
struct SettingRow: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let kind: SettingRowKind
    /// 占位/默认值；picker 行给出可选项。
    var value: String?
    var options: [String]?
    /// 仅 button 行：动作标识，控制器侧映射到对应处理。
    var action: String?
}

/// 设置分组。
struct SettingsSection: Codable, Identifiable, Equatable {
    let title: String
    var rows: [SettingRow]
    var id: String { title }
}

/// 参考包设置页全量分组与控件清单（结构级对齐，见 REFERENCE_LAYOUT.md 第 3 节）。
/// 具体取值与 `ReceiverConfiguration` 对应；本模型只描述页面结构，不绑定私有接口。
enum SettingsModel {

    /// 主页卡片顺序。
    static let homeCards: [HomeCard] = [.browser, .carLife, .airPlay, .carLinkRelay, .ipadReceiver]

    /// 设置分组，按参考包页面顺序排列。
    static let referenceSections: [SettingsSection] = [
        SettingsSection(title: "连接与输出", rows: [
            SettingRow(id: "output", title: "当前输出", kind: .picker,
                       options: ["本机 CarPlay", "浏览器", "CarLife", "AirPlay", "CarLink 中继", "iPad 接收屏"]),
            SettingRow(id: "sound", title: "声音输出", kind: .picker,
                       options: ["由 iPhone 输出", "由接收设备播放", "随画面传输（Wi-Fi）"]),
            SettingRow(id: "wifiAudio", title: "Wi-Fi 伴音", kind: .switch, value: "true"),
        ]),
        SettingsSection(title: "输出设置 · 画面规格", rows: [
            SettingRow(id: "resolution", title: "分辨率", kind: .picker,
                       options: ["480P", "720P", "1080P", "2K", "4K"]),
            SettingRow(id: "fps", title: "帧率", kind: .picker,
                       options: ["30", "35", "40", "45", "50", "55", "60"]),
            SettingRow(id: "codec", title: "视频编码", kind: .picker,
                       options: ["H.264", "H.265", "JPEG"]),
            SettingRow(id: "performance", title: "浏览器性能", kind: .picker,
                       options: ["自动", "质量优先", "速度优先"]),
            SettingRow(id: "orientation", title: "方向", kind: .picker,
                       options: ["横屏", "竖屏", "左舵", "右舵"]),
            SettingRow(id: "aspectRatio", title: "画面比例", kind: .picker),
            SettingRow(id: "iconSize", title: "图标大小", kind: .picker,
                       options: ["较小", "默认", "大"]),
            SettingRow(id: "hardwareDecode", title: "硬件解码", kind: .switch, value: "true"),
        ]),
        SettingsSection(title: "后台与画中画", rows: [
            SettingRow(id: "pictureInPicture", title: "画中画", kind: .switch, value: "true"),
            SettingRow(id: "keepAliveLock", title: "锁屏与后台继续运行", kind: .switch, value: "true"),
            SettingRow(id: "leaveBehavior", title: "离开 App 时", kind: .picker,
                       options: ["继续运行", "自动开启画中画", "停止 CarPlay"]),
        ]),
        SettingsSection(title: "Wi-Fi 与网络", rows: [
            SettingRow(id: "wifiPreset", title: "Wi-Fi 预设", kind: .picker),
            SettingRow(id: "addWifi", title: "添加 Wi-Fi", kind: .button, action: "add-wifi"),
            SettingRow(id: "editWifi", title: "编辑当前预设", kind: .button, action: "edit-wifi"),
            SettingRow(id: "channel", title: "兼容信道", kind: .stepper, value: "36"),
            SettingRow(id: "readCurrentWifi", title: "读取当前 Wi-Fi", kind: .button, action: "read-wifi"),
        ]),
        SettingsSection(title: "地址与证书", rows: [
            SettingRow(id: "httpPort", title: "HTTP 端口", kind: .textField, value: "9888"),
            SettingRow(id: "httpsPort", title: "HTTPS 端口", kind: .textField, value: "9889"),
            SettingRow(id: "httpsMode", title: "HTTPS 模式", kind: .picker,
                       options: ["HTTP 兼容", "HTTPS 低延迟", "自动（随帧率）"]),
            SettingRow(id: "domain", title: "DuckDNS 域名", kind: .textField),
            SettingRow(id: "token", title: "Token", kind: .textField),
            SettingRow(id: "importP12", title: "导入 P12 证书", kind: .button, action: "import-p12"),
            SettingRow(id: "rootCertSHA", title: "HTTPS 根证书 SHA-256", kind: .info),
        ]),
        SettingsSection(title: "车辆配对", rows: [
            SettingRow(id: "scan", title: "扫描附近车辆", kind: .button, action: "scan"),
            SettingRow(id: "paired", title: "已配对车辆", kind: .picker),
            SettingRow(id: "pairSetup", title: "建立本机配对", kind: .button, action: "pair-setup"),
            SettingRow(id: "deletePair", title: "删除本机配对记录", kind: .button, action: "delete-pair"),
        ]),
        SettingsSection(title: "诊断与实验", rows: [
            SettingRow(id: "log", title: "日志", kind: .button, action: "view-log"),
            SettingRow(id: "stats", title: "统计预览", kind: .button, action: "view-stats"),
            SettingRow(id: "testTransport", title: "测试本机传输能力", kind: .button, action: "test-transport"),
            SettingRow(id: "experimental", title: "实验性功能", kind: .switch, value: "false"),
        ]),
        SettingsSection(title: "关于", rows: [
            SettingRow(id: "version", title: "版本信息", kind: .info),
            SettingRow(id: "github", title: "GitHub 项目", kind: .button, action: "open-github"),
            SettingRow(id: "checkUpdate", title: "检查更新", kind: .button, action: "check-update"),
            SettingRow(id: "feedback", title: "反馈与建议", kind: .button, action: "feedback"),
            SettingRow(id: "donate", title: "支持致谢", kind: .button, action: "donate"),
        ]),
    ]
}
