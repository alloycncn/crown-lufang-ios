import UIKit

/// 设置页：对齐参考包 app-settings.png。
/// 三组（设备与网络 / 播放与后台 / MY CARPLAY），每行左侧蓝色圆角方块图标，右侧详情或开关。
final class SettingsPageController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var tableView: UITableView!
    private var sections: [SettingsSection] = []

    private var backgroundEnabled = true
    private var pipTiming = "离开 App 时"

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "设置"

        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "完成", style: .done, target: self, action: #selector(close))

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = Theme.background
        tableView.separatorColor = Theme.divider
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 0)
        tableView.register(IconRowCell.self, forCellReuseIdentifier: "IconRowCell")
        view.addSubview(tableView)

        reloadModel()
    }

    private func reloadModel() {
        sections = SettingsModel.sections(
            outputName: OutputChoice.crownRelay.title,
            wifiPreset: WiFiPresetStore.displayName)
        tableView.reloadData()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !sections.isEmpty { reloadModel() }
    }

    @objc private func close() {
        dismiss(animated: true)
    }

    // MARK: - 数据源

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].title
    }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let header = view as? UITableViewHeaderFooterView else { return }
        header.textLabel?.textColor = Theme.textSecondary
        header.textLabel?.font = .systemFont(ofSize: 13, weight: .regular)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "IconRowCell", for: indexPath) as! IconRowCell
        var row = sections[indexPath.section].rows[indexPath.row]
        if row.action == "background" { row.isOn = backgroundEnabled }
        if row.action == "pip" { row.detail = pipTiming }
        cell.configure(row: row)
        cell.onToggle = { [weak self] isOn in
            guard let self = self else { return }
            if row.action == "background" { self.backgroundEnabled = isOn }
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section].rows[indexPath.row]
        guard row.kind != .toggle else { return }
        handle(action: row.action)
    }

    // MARK: - 动作

    private func handle(action: String?) {
        switch action {
        case "output":
            push(OutputPickerController())
        case "params":
            push(OutputSettingsController())
        case "wifi-preset":
            push(AddWiFiController())
        case "pip":
            presentPicker(title: "画中画开启时机", options: ["离开 App 时", "立即开启", "不开启"]) { [weak self] value in
                self?.pipTiming = value
                self?.reloadModel()
            }
        default:
            toast("该功能待接入")
        }
    }

    private func push(_ controller: UIViewController) {
        navigationController?.pushViewController(controller, animated: true)
    }

    private func presentPicker(title: String, options: [String], done: @escaping (String) -> Void) {
        let sheet = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for option in options {
            sheet.addAction(UIAlertAction(title: option, style: .default) { _ in done(option) })
        }
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        present(sheet, animated: true)
    }

    private func toast(_ text: String) {
        let alert = UIAlertController(title: nil, message: text, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) { alert.dismiss(animated: true) }
    }
}
