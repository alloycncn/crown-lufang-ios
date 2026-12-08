import UIKit

final class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // 预留：后台保活（静音循环音频）、网络会话身份初始化等接入点。
        // 上游 CarWithin 的 BackgroundKeepAlive / 私有会话在此挂载，本期骨架先留空。
        return true
    }

    // MARK: - 后台/会话预留

    func applicationDidEnterBackground(_ application: UIApplication) {
        // TODO: 维持后台音频/画中画兜底，对齐上游 BackgroundKeepAlive。
    }

    func applicationWillEnterForeground(_ application: UIApplication) {
        // TODO: 断线重连状态恢复。
    }
}
