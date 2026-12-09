import UIKit

/// 全局视觉规范，像素级对齐参考包《My Carplay》iPhone 真主页与设置页
/// （test-evidence/app-home.png、app-settings.png、app-output.png、app-outputset.png）。
///
/// 参考 App 是**浅色主题**：浅灰页面底 + 纯白卡片 + 深蓝主状态卡 + 蓝色强调。
/// 色值均由截图直接取样：页面底 #F2F1F6、白卡 #FFFFFF、深蓝卡 #1E3357、
/// 卡内行 #374969、浅蓝按钮 #ACDEFD、强调蓝 #1358AC、副文字灰 #8B8A8D。
enum Theme {

    // MARK: - 颜色

    /// 页面浅灰底（取样 #F2F1F6）。
    static let background = UIColor(red: 0.949, green: 0.945, blue: 0.965, alpha: 1)

    /// 纯白卡片 / 导航条底。
    static let card = UIColor.white

    /// 主状态卡深蓝（取样 #1E3357）。
    static let navy = UIColor(red: 0.118, green: 0.200, blue: 0.341, alpha: 1)

    /// 深蓝卡内的半透明行（取样 #374969）。
    static let navyRow = UIColor(red: 0.216, green: 0.286, blue: 0.412, alpha: 1)

    /// 深蓝卡上的浅蓝主按钮（取样 #ACDEFD）。
    static let lightBlueButton = UIColor(red: 0.675, green: 0.871, blue: 0.992, alpha: 1)

    /// 白卡内的淡蓝次按钮。
    static let paleBlueButton = UIColor(red: 0.863, green: 0.925, blue: 0.973, alpha: 1)

    /// 强调蓝：蓝字、图标底块、链接（取样 #1358AC）。
    static let accent = UIColor(red: 0.075, green: 0.345, blue: 0.675, alpha: 1)

    /// 主文字黑。
    static let textPrimary = UIColor.black

    /// 副文字灰（取样 #8B8A8D）。
    static let textSecondary = UIColor(red: 0.545, green: 0.541, blue: 0.553, alpha: 1)

    /// 深蓝卡上的说明文字（白 65%）。
    static let textOnNavy = UIColor.white.withAlphaComponent(0.66)

    /// 分隔线（取样 #E5E5EA 系）。
    static let divider = UIColor(red: 0.898, green: 0.898, blue: 0.918, alpha: 1)

    /// 状态点青绿。
    static let stateOnline = UIColor(red: 0.490, green: 0.780, blue: 0.753, alpha: 1)
    static let stateIdle   = UIColor(red: 0.545, green: 0.541, blue: 0.553, alpha: 1)

    // MARK: - 布局

    /// 内容左右边距（截图 3x 下约 60px）。
    static let side: CGFloat = 20
    /// 卡片之间垂直间距。
    static let cardSpacing: CGFloat = 22
    /// 卡片圆角（截图大圆角）。
    static let cardRadius: CGFloat = 22
    /// 卡片内部留白。
    static let cardPadding: CGFloat = 16

    // MARK: - 字体

    static func titleHero() -> UIFont { .systemFont(ofSize: 34, weight: .bold) }
    static func cardTitle() -> UIFont { .systemFont(ofSize: 17, weight: .semibold) }
    static func rowTitle() -> UIFont { .systemFont(ofSize: 17, weight: .regular) }
    static func subText() -> UIFont { .systemFont(ofSize: 13, weight: .regular) }
    static func bodyText() -> UIFont { .systemFont(ofSize: 15, weight: .regular) }
    static func buttonTitle() -> UIFont { .systemFont(ofSize: 17, weight: .semibold) }
}
