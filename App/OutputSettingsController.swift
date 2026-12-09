import UIKit

/// 输出设置页：对齐参考包 app-outputset.png。
/// 上组「皇冠 无线亿联」：连接方式 / 车机 IP 地址 / 等待启动 CarPlay；
/// 下组「车机画面」：画面尺寸 / 画面圆角 / Dock 布局 / 目标帧率，底部为自适应说明。
final class OutputSettingsController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var tableView: UITableView!

    /// 输出配置：分辨率与帧率都会持久化，并在与车机协商时作为手机端意愿下发。
    private var config = ConfigStore.load()

    private var connectMode: String {
        get { UserDefaults.standard.string(forKey: "crownlufang.connectMode") ?? "手机连车机 Wi-Fi" }
        set { UserDefaults.standard.set(newValue, forKey: "crownlufang.connectMode") }
    }
    private var carIP: String {
        get { UserDefaults.standard.string(forKey: "crownlufang.carIP") ?? "192.168.43.1" }
        set { UserDefaults.standard.set(newValue, forKey: "crownlufang.carIP") }
    }
    private var roundedCorners = false
    private var dockLayout = "标准"

    private var resolution: String {
        (ResolutionChoice(rawValue: config.resolutionIndex) ?? .auto).title
    }
    private var frameRate: String {
        config.fps == 0 ? "自动（车机决定）" : "固定 \(config.fps) FPS"
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "输出设置"

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = Theme.background
        tableView.separatorColor = Theme.divider
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 60, bottom: 0, right: 0)
        tableView.register(IconRowCell.self, forCellReuseIdentifier: "IconRowCell")
        view.addSubview(tableView)
    }

    private var sections: [(header: String, footer: String?, rows: [SettingRow])] {
        [
            ("皇冠 无线亿联", nil, [
                SettingRow(title: "连接方式", icon: "wifi", detail: connectMode, kind: .picker, action: "mode"),
                SettingRow(title: "车机 IP 地址", icon: nil, detail: carIP, kind: .value, action: "ip"),
                SettingRow(title: "等待启动 CarPlay", icon: "slider.horizontal.3", detail: nil, kind: .value),
            ]),
            ("车机画面", "车机端始终全屏显示：降低分辨率只减少编码像素、换取更高帧率，不会留黑边。分辨率与帧率由两端协商，车机端的选择优先；出画帧率持续不足时自动降到 30 FPS。", [
                SettingRow(title: "画面尺寸", icon: "rectangle.compress.vertical", detail: resolution, kind: .picker, action: "size"),
                SettingRow(title: "画面圆角", icon: "rectangle.roundedbottom", detail: nil, kind: .toggle, isOn: roundedCorners, action: "corner"),
                SettingRow(title: "Dock 布局", icon: "rectangle.split.3x1", detail: dockLayout, kind: .picker, action: "dock"),
                SettingRow(title: "目标帧率", icon: "speedometer", detail: frameRate, kind: .picker, action: "fps"),
            ]),
        ]
    }

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].rows.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].header
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        sections[section].footer
    }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let header = view as? UITableViewHeaderFooterView else { return }
        header.textLabel?.textColor = Theme.textSecondary
        header.textLabel?.font = .systemFont(ofSize: 13, weight: .regular)
    }

    func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
        guard let footer = view as? UITableViewHeaderFooterView else { return }
        footer.textLabel?.textColor = Theme.textSecondary
        footer.textLabel?.font = .systemFont(ofSize: 13, weight: .regular)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "IconRowCell", for: indexPath) as! IconRowCell
        let row = sections[indexPath.section].rows[indexPath.row]
        cell.configure(row: row)
        cell.onToggle = { [weak self] isOn in
            self?.roundedCorners = isOn
        }
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section].rows[indexPath.row]
        guard row.kind != .toggle else { return }

        switch row.action {
        case "mode":
            pick(title: "连接方式", options: ["手机连车机 Wi-Fi", "车机连手机热点（实验）"], current: connectMode) { self.connectMode = $0 }
        case "size":
            pick(title: "画面尺寸", options: ResolutionChoice.allCases.map { $0.title }, current: resolution) { [weak self] option in
                guard let self = self,
                      let choice = ResolutionChoice.allCases.first(where: { $0.title == option }) else { return }
                self.config.resolutionIndex = choice.rawValue
                self.saveConfig()
            }
        case "dock":
            pick(title: "Dock 布局", options: ["标准", "紧凑", "隐藏"], current: dockLayout) { self.dockLayout = $0 }
        case "fps":
            pick(title: "目标帧率", options: ["自动（车机决定）", "固定 30 FPS", "固定 60 FPS"], current: frameRate) { [weak self] option in
                guard let self = self else { return }
                switch option {
                case "固定 30 FPS": self.config.fps = 30
                case "固定 60 FPS": self.config.fps = 60
                default:            self.config.fps = 0
                }
                self.saveConfig()
            }
        case "ip":
            editIP()
        default:
            break
        }
    }

    private func saveConfig() {
        ConfigStore.save(config)
        tableView.reloadData()
    }

    private func pick(title: String, options: [String], current: String, done: @escaping (String) -> Void) {
        let sheet = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for option in options {
            let display = option == current ? "✓ " + option : option
            sheet.addAction(UIAlertAction(title: display, style: .default) { [weak self] _ in
                done(option)
                self?.tableView.reloadData()
            })
        }
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        present(sheet, animated: true)
    }

    private func editIP() {
        let alert = UIAlertController(title: "车机 IP 地址", message: nil, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = self.carIP
            field.keyboardType = .numbersAndPunctuation
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak self] _ in
            guard let self = self else { return }
            if let text = alert.textFields?.first?.text, !text.isEmpty {
                self.carIP = text
                self.tableView.reloadData()
            }
        })
        present(alert, animated: true)
    }
}

