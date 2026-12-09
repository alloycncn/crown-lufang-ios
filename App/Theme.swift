import UIKit

/// 全局视觉规范，像素级对齐参考包《My Carplay》真机主页（见 test-evidence/mycar-home*.png）。
///
/// 色值均由参考截图直接取样：页面底 #05070B、卡片 #121C26、小按钮 #5A595B、
/// 主按钮 #606061、开关与单选选中青绿 #7DC7C0、输入下划线 #29323B。
enum Theme {

    // MARK: - 颜色

    /// 页面近黑底色（取样 gap_between_cards / top_bg）。
    static let background = UIColor(red: 0.020, green: 0.027, blue: 0.043, alpha: 1) // #05070b

    /// 卡片深蓝灰底（取样 card_inner #121C26）。
    static let card = UIColor(red: 0.071, green: 0.110, blue: 0.149, alpha: 1) // #121c26

    /// 卡片按压/高亮底。
    static let cardHighlight = UIColor(red: 0.098, green: 0.141, blue: 0.184, alpha: 1) // #19242f

    /// 卡片内小按钮底：复制 / 连接车机 / 重试 / 建立中继（取样 #5A595B）。
    static let chip = UIColor(red: 0.353, green: 0.349, blue: 0.357, alpha: 1) // #5a595b

    /// 主操作按钮底：开始投屏（取样 #606061）。
    static let button = UIColor(red: 0.376, green: 0.376, blue: 0.380, alpha: 1) // #606061

    /// 主文字（取样 #F7F7F7）。
    static let textPrimary = UIColor(red: 0.969, green: 0.969, blue: 0.969, alpha: 1)

    /// 次级文字 / 状态 / 副文案（灰蓝）。
    static let textSecondary = UIColor(red: 0.541, green: 0.592, blue: 0.651, alpha: 1) // #8a97a6

    /// 强调蓝。
    static let accent = UIColor(red: 0.039, green: 0.518, blue: 1.000, alpha: 1) // #0a84ff

    /// 细分隔线（半透明白）。
    static let divider = UIColor.white.withAlphaComponent(0.08)

    /// 输入框下划线（取样 #29323B）。
    static let fieldLine = UIColor(red: 0.161, green: 0.196, blue: 0.231, alpha: 1) // #29323b

    // MARK: - 状态色

    static let stateIdle     = UIColor(red: 0.541, green: 0.592, blue: 0.651, alpha: 1) // #8a97a6
    static let stateConnect  = UIColor(red: 1.000, green: 0.620, blue: 0.040, alpha: 1) // #ff9f0a
    /// 开关与单选选中的青绿（取样 #7DC7C0）。
    static let stateOnline   = UIColor(red: 0.490, green: 0.780, blue: 0.753, alpha: 1) // #7dc7c0
    static let stateError    = UIColor(red: 1.000, green: 0.271, blue: 0.227, alpha: 1) // #ff453a

    // MARK: - 布局

    /// 卡片左右边距。
    static let side: CGFloat = 16
    /// 卡片之间垂直间距。
    static let cardSpacing: CGFloat = 12
    /// 卡片圆角。
    static let cardRadius: CGFloat = 14
    /// 卡片内部左右留白。
    static let cardPadding: CGFloat = 16
    /// 卡片内小按钮圆角。
    static let chipRadius: CGFloat = 5

    // MARK: - 字体

    static func titleHero() -> UIFont { .systemFont(ofSize: 30, weight: .bold) }
    static func cardTitle() -> UIFont { .systemFont(ofSize: 17, weight: .bold) }
    static func rowTitle() -> UIFont { .systemFont(ofSize: 16, weight: .regular) }
    static func subText() -> UIFont { .systemFont(ofSize: 13, weight: .regular) }
    static func buttonTitle() -> UIFont { .systemFont(ofSize: 15, weight: .regular) }
}
