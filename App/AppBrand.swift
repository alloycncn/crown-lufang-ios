import Foundation

/// 产品品牌常量。
///
/// 目标车型：丰田（Toyota）皇冠路放；本骨架对外展示名、占位包名按此统一。
/// 参考包《My Carplay》仅作结构对照，不沿用其 Ford 包名与文案。
enum AppBrand {
    /// 对外展示名（接收页状态文案、主页标题使用）。
    static let displayName = "皇冠路放"
    /// 车厂品牌名。
    static let brand = "Toyota 丰田"
    /// 占位 Bundle ID；侧载签名时按实际开发者账号调整。
    static let bundleID = "com.toyota.crown.lufang"
    /// 支持邮箱占位，沿用参考包反馈渠道位，上线前替换。
    static let supportEmail = ""
}
