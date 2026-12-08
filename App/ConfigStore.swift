import Foundation

/// 输出与接收配置的本地持久化（UserDefaults 存 JSON）。
/// 对应上游 Settings 里可回写的取值；会话/身份链路不在本持久化范围。
enum ConfigStore {

    private static let key = "crownlufang.receiver.config"

    /// 读取配置；缺失或解码失败时回落到默认值。
    static func load() -> ReceiverConfiguration {
        guard let data = UserDefaults.standard.data(forKey: key),
              let config = try? JSONDecoder().decode(ReceiverConfiguration.self, from: data) else {
            return .default
        }
        return config
    }

    /// 保存配置。
    static func save(_ config: ReceiverConfiguration) {
        guard let data = try? JSONEncoder().encode(config) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
