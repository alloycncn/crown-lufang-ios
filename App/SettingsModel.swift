import Foundation

/// 设置行的控件类型。
enum SettingRowKind {
    case navigation   // 可点进行下一页
    case toggle       // 开关
    case picker       // 选择（右侧带上下箭头）
    case value        // 只读数值
    case action       // 动作
}

/// 设置页一行：图标 + 标题 + 右侧详情。
struct SettingRow {
    let title: String
    /// SF Symbol 名；为空时使用皇冠图标。
    let icon: String?
    /// 右侧详情文字。
    var detail: String?
    /// 标题下方的第二行说明（用于输出选择页）。
    var subtitle: String?
    var kind: SettingRowKind = .navigation
    /// 仅 toggle 行使用。
    var isOn: Bool = false
    /// 动作标识。
    var action: String?
}

struct SettingsSection {
    let title: String
    var rows: [SettingRow]
}

/// 设置页结构，对齐参考包（test-evidence/app-settings.png）三组。
enum SettingsModel {

    static func sections(outputName: String, wifiPreset: String?) -> [SettingsSection] {
        [
            SettingsSection(title: "设备与网络", rows: [
                SettingRow(title: "投屏输出", icon: "arrow.up.forward.square", detail: outputName, kind: .navigation, action: "output"),
                SettingRow(title: "连接参数", icon: "slider.horizontal.3", detail: nil, kind: .navigation, action: "params"),
                SettingRow(title: "Wi-Fi 预设", icon: "wifi", detail: wifiPreset ?? "未选择", kind: .navigation, action: "wifi-preset"),
                SettingRow(title: "Wi-Fi 与网络", icon: "globe", detail: nil, kind: .navigation, action: "network"),
            ]),
            SettingsSection(title: "播放与后台", rows: [
                SettingRow(title: "锁屏与后台继续运行", icon: "lock.fill", detail: nil, kind: .toggle, isOn: true, action: "background"),
                SettingRow(title: "画中画开启时机", icon: "rectangle.on.rectangle", detail: "离开 App 时", kind: .picker, action: "pip"),
                SettingRow(title: "高级设置", icon: "ellipsis.circle", detail: nil, kind: .navigation, action: "advanced"),
            ]),
            SettingsSection(title: "MY CARPLAY", rows: [
                SettingRow(title: "使用说明", icon: "book.fill", detail: nil, kind: .navigation, action: "help"),
                SettingRow(title: "邮件反馈", icon: "envelope.fill", detail: nil, kind: .navigation, action: "mail"),
                SettingRow(title: "关于", icon: "info.circle.fill", detail: nil, kind: .navigation, action: "about"),
            ]),
        ]
    }
}

/// 投屏输出可选通道，对齐参考包 app-output.png 四项。
enum OutputChoice: String, CaseIterable {
    case crownRelay
    case carLife
    case browser
    case airPlay

    var title: String {
        switch self {
        case .crownRelay: return AppBrand.vehicleName
        case .carLife:    return "CarLife"
        case .browser:    return "浏览器"
        case .airPlay:    return "AirPlay"
        }
    }

    var subtitle: String {
        switch self {
        case .crownRelay: return AppBrand.vehicleSubtitle
        case .carLife:    return "支持 CarLife 的车机"
        case .browser:    return "通过同一网络中的浏览器播放"
        case .airPlay:    return "通过 AirPlay 接收设备播放"
        }
    }

    /// SF Symbol；crownRelay 用皇冠位图。
    var icon: String? {
        switch self {
        case .crownRelay: return nil
        case .carLife:    return "car.fill"
        case .browser:    return "globe"
        case .airPlay:    return "airplayvideo"
        }
    }
}
