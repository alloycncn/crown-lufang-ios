import UIKit

/// 全局视觉规范，对齐参考包《My Carplay》真机主页深色卡片风格（见 test-evidence/mycar-home*.png）。
///
/// 配色取自参考真机截图：近黑底、深蓝灰大圆角卡片、白色粗体标题、灰蓝副文案、强调蓝。
enum Theme {

    // MARK: - 颜色

    /// 页面近黑底色。
    static let background = UIColor(red: 0.020, green: 0.027, blue: 0.043, alpha: 1) // #05070b

    /// 卡片深蓝灰底。
    static let card = UIColor(red: 0.071, green: 0.102, blue: 0.141, alpha: 1) // #121a24

    /// 卡片按压/高亮底。
    static let cardHighlight = UIColor(red: 0.102, green: 0.141, blue: 0.188, alpha: 1) // #1a2430

    /// 主操作按钮底。
    static let button = UIColor(red: 0.173, green: 0.212, blue: 0.267, alpha: 1) // #2c3644

    /// 卡片内小按钮（复制/连接/重试）底。
    static let chip = UIColor(red: 0.227, green: 0.259, blue: 0.302, alpha: 1) // #3a424d

    /// 主文字。
    static let textPrimary = UIColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1)

    /// 次级文字 / 状态 / 副文案（灰蓝）。
    static let textSecondary = UIColor(red: 0.541, green: 0.592, blue: 0.651, alpha: 1) // #8a97a6

    /// 强调蓝。
    static let accent = UIColor(red: 0.039, green: 0.518, blue: 1.000, alpha: 1) // #0a84ff

    /// 细分隔线（半透明白）。
    static let divider = UIColor.white.withAlphaComponent(0.08)

    // MARK: - 状态色

    static let stateIdle     = UIColor(red: 0.541, green: 0.592, blue: 0.651, alpha: 1) // #8a97a6
    static let stateConnect  = UIColor(red: 1.000, green: 0.620, blue: 0.040, alpha: 1) // #ff9f0a
    static let stateOnline   = UIColor(red: 0.190, green: 0.810, blue: 0.350, alpha: 1) // #30d158
    static let stateError    = UIColor(red: 1.000, green: 0.271, blue: 0.227, alpha: 1) // #ff453a

    // MARK: - 布局

    /// 卡片左右边距。
    static let side: CGFloat = 16
    /// 卡片之间垂直间距。
    static let cardSpacing: CGFloat = 14
    /// 卡片圆角。
    static let cardRadius: CGFloat = 16
    /// 卡片内部左右留白。
    static let cardPadding: CGFloat = 18

    // MARK: - 字体

    static func titleHero() -> UIFont { .systemFont(ofSize: 28, weight: .bold) }
    static func cardTitle() -> UIFont { .systemFont(ofSize: 17, weight: .semibold) }
    static func rowTitle() -> UIFont { .systemFont(ofSize: 16, weight: .regular) }
    static func subText() -> UIFont { .systemFont(ofSize: 13, weight: .regular) }
    static func buttonTitle() -> UIFont { .systemFont(ofSize: 17, weight: .semibold) }
}
