import UIKit

/// 设置页控制器骨架（程序式 UIKit，对齐参考包 SettingsPageController / SettingsSection / SettingsRow）。
///
/// 页面结构来自 `SettingsModel.referenceSections`；本文件只搭表视图骨架与行控件接入点，
/// 实际取值读写绑定到 `ReceiverConfiguration`，私有接口接入点在 TODO 处标注。
class SettingsPageController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var tableView: UITableView!
    private let sections = SettingsModel.referenceSections

    override func viewDidLoad() {
        super.viewDidLoad()
        title = AppBrand.displayName + " · 设置"
        view.backgroundColor = UIColor(red: 0.02, green: 0.03, blue: 0.04, alpha: 1)

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        view.addSubview(tableView)

        // TODO: 注册自定义单元格（开关行 / 选择行 / 输入行 / 动作行）。
    }

    // MARK: - UITableViewDataSource

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let row = sections[indexPath.section].rows[indexPath.row]
        let cell = UITableViewCell(style: .value1, reuseIdentifier: "row")
        cell.textLabel?.text = row.title
        cell.detailTextLabel?.text = row.value
        cell.accessoryType = row.kind == .button ? .disclosureIndicator : .none
        // TODO: 按 row.kind 装配对应控件：switch / picker / textField / stepper；
        // 选择项来自 row.options，当前值回写 `ReceiverConfiguration`。
        return cell
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section].rows[indexPath.row]
        guard let action = row.action else { return }
        handle(action: action)
    }

    // MARK: - 动作接入点

    /// 动作分发：各动作在此绑定到对应服务端方法，骨架阶段先留日志。
    private func handle(action: String) {
        switch action {
        case "add-wifi":        break
        case "edit-wifi":       break
        case "read-wifi":       break
        case "import-p12":      break
        case "scan":            break
        case "pair-setup":      break
        case "delete-pair":     break
        case "view-log":        break
        case "view-stats":      break
        case "test-transport":  break
        case "open-github":     break
        case "check-update":    break
        case "feedback":        break
        case "donate":          break
        default: break
        }
        // TODO: 把动作接到 CarWithin 会话/持久化/身份导入对应链路。
    }
}
