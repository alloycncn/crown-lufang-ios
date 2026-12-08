import UIKit

/// 主页：状态大卡 + 启动按钮 + 连接卡片 + 设置入口（程序式 UIKit）。
///
/// 结构对齐参考包主页（REFERENCE_LAYOUT.md 第 2 节）；本期会话链路为本地占位，
/// 私有 CarPlay / 媒体会话接入点在 TODO 处标注。
final class HomeViewController: UIViewController {

    // MARK: - 会话状态（本地占位）

    enum SessionState {
        case idle, connecting, connected, error

        var text: String {
            switch self {
            case .idle:       return "未连接"
            case .connecting: return "连接中…"
            case .connected:  return "已连接"
            case .error:      return "出错"
            }
        }

        var color: UIColor {
            switch self {
            case .idle:       return .systemGray
            case .connecting: return UIColor(red: 1.00, green: 0.62, blue: 0.04, alpha: 1) // #ff9f0a
            case .connected:  return UIColor(red: 0.19, green: 0.81, blue: 0.35, alpha: 1) // #30d158
            case .error:      return UIColor(red: 1.00, green: 0.25, blue: 0.23, alpha: 1) // #ff453a
            }
        }
    }

    private enum Section: Int, CaseIterable {
        case status, primary, cards, settings
    }

    private var tableView: UITableView!
    private var state: SessionState = .idle
    private var config: ReceiverConfiguration = ConfigStore.load()
    private let cards = SettingsModel.homeCards

    override func viewDidLoad() {
        super.viewDidLoad()
        title = AppBrand.displayName
        view.backgroundColor = UIColor(red: 0.02, green: 0.03, blue: 0.04, alpha: 1)

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        view.addSubview(tableView)
    }
}

// MARK: - UITableViewDataSource / Delegate

extension HomeViewController: UITableViewDataSource, UITableViewDelegate {

    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        guard let section = Section(rawValue: section) else { return 0 }
        switch section {
        case .status, .primary, .settings: return 1
        case .cards: return cards.count
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        guard let section = Section(rawValue: section) else { return nil }
        switch section {
        case .status:   return AppBrand.brand
        case .cards:    return "车机连接"
        case .settings: return "输出与声音"
        case .primary:  return nil
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell: UITableViewCell
        let reuse = "cell"
        if let reused = tableView.dequeueReusableCell(withIdentifier: reuse) {
            cell = reused
        } else {
            cell = UITableViewCell(style: .value1, reuseIdentifier: reuse)
        }
        cell.textLabel?.textColor = .white
        cell.detailTextLabel?.textColor = .secondaryLabel
        cell.backgroundColor = UIColor(red: 0.07, green: 0.09, blue: 0.14, alpha: 1)
        cell.accessoryType = .none

        guard let section = Section(rawValue: indexPath.section) else { return cell }
        switch section {
        case .status:
            cell.textLabel?.text = state.text
            cell.textLabel?.textColor = state.color
            cell.detailTextLabel?.text = "输出：\(config.output.title) · \(config.fps) fps"
            // 状态点
            let dot = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 12))
            dot.backgroundColor = state.color
            dot.layer.cornerRadius = 6
            cell.accessoryView = dot

        case .primary:
            cell.textLabel?.text = state == .connected || state == .connecting ? "停止投屏" : "启动投屏"
            cell.textLabel?.textColor = UIColor(red: 0.04, green: 0.52, blue: 1.00, alpha: 1) // #0a84ff
            cell.textLabel?.textAlignment = .center

        case .cards:
            let card = cards[indexPath.row]
            cell.textLabel?.text = card.title
            cell.accessoryType = .disclosureIndicator
            cell.detailTextLabel?.text = "未连接"

        case .settings:
            cell.textLabel?.text = "输出设置 · 画面规格"
            cell.accessoryType = .disclosureIndicator
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard let section = Section(rawValue: indexPath.section) else { return }
        switch section {
        case .status:
            break
        case .primary:
            toggleSession()
        case .cards:
            // TODO: 按 card 接入对应通道：浏览器服务 / CarLife / AirPlay / CarLink 中继 / iPad 接收屏。
            let card = cards[indexPath.row]
            presentToast("「\(card.title)」通道待接入")
        case .settings:
            navigationController?.pushViewController(SettingsPageController(), animated: true)
        }
    }
}

// MARK: - 动作占位

private extension HomeViewController {

    func toggleSession() {
        // TODO: 挂接上游会话生命周期（建 WS 服务端、协商格式、收发二进制帧）。
        // 本期仅在本地切换状态文案，不发起真实连接。
        if state == .connected || state == .connecting {
            state = .idle
        } else {
            state = .connecting
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                guard let self = self else { return }
                // 骨架阶段：连接中回落到未连接；真实链路就绪后改为已连接/出错。
                self.state = .idle
                self.tableView.reloadData()
            }
        }
        tableView.reloadData()
    }

    func presentToast(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { alert.dismiss(animated: true) }
    }
}

// MARK: - 输出通道标题

private extension ReceiverOutput {
    var title: String {
        switch self {
        case .localCarPlay: return "本机 CarPlay"
        case .browser:      return "浏览器"
        case .carLife:      return "CarLife"
        case .airPlay:      return "AirPlay"
        case .carLinkRelay: return "CarLink 中继"
        case .ipadReceiver: return "iPad 接收屏"
        }
    }
}
