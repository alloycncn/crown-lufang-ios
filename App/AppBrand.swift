import Foundation

/// 产品品牌常量。
///
/// 目标车型：丰田（Toyota）皇冠路放；参考包《My Carplay》仅作结构对照，
/// 其「福特 / 锐界 L」文案与图标在本项目统一替换为丰田皇冠。
enum AppBrand {
    /// 对外展示名（主页大标题、设置页使用）。
    static let displayName = "皇冠路放"
    /// 车厂品牌名。
    static let brand = "Toyota 丰田"
    /// 车辆 / 输出通道名称，对应参考包「锐界 L 无线亿联」。
    static let vehicleName = "皇冠 无线亿联"
    /// 输出通道副标题，对应参考包「福特车机 · 原厂无线亿联」。
    static let vehicleSubtitle = "丰田皇冠 · 原厂无线亿联"
    /// 主页副标题声明。
    static let tagline = "本软件免费分享，如付费取得请警惕诈骗"
    /// 占位 Bundle ID；侧载签名时按实际开发者账号调整。
    static let bundleID = "com.toyota.crown.lufang"
    /// 支持邮箱占位，上线前替换。
    static let supportEmail = ""
}
