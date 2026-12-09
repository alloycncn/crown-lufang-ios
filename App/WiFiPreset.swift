import Foundation

/// 车机 Wi-Fi 预设（对齐参考包「添加 Wi-Fi」页字段）。
///
/// 参考包只在本机保存名称、密码、是否开放网络与兼容信道四项，
/// 「返回自动保存，同名网络会更新原预设」。
struct WiFiPreset: Codable, Equatable {
    var name: String
    var password: String
    var isOpen: Bool
    var channel: Int

    static let defaultChannel = 36
}

/// 预设的本地持久化（UserDefaults，单条预设，同名覆盖）。
enum WiFiPresetStore {

    private static let key = "crownlufang.wifi.preset"

    static var current: WiFiPreset? {
        get {
            guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
            return try? JSONDecoder().decode(WiFiPreset.self, from: data)
        }
        set {
            if let value = newValue, !value.name.isEmpty,
               let data = try? JSONEncoder().encode(value) {
                UserDefaults.standard.set(data, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }

    /// 主页 / 设置页显示的预设名，未设置为 nil。
    static var displayName: String? {
        guard let preset = current, !preset.name.isEmpty else { return nil }
        return preset.name
    }
}

extension Notification.Name {
    /// Wi-Fi 预设保存后广播，主页与设置页据此刷新文案。
    static let wifiPresetChanged = Notification.Name("crownlufang.wifiPresetChanged")
}
