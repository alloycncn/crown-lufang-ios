import UIKit

/// 输出设置页：对齐参考包 app-outputset.png。
/// 上组「皇冠 无线亿联」：连接方式 / 车机 IP 地址 / 等待启动 CarPlay；
/// 下组「车机画面」：画面尺寸 / 画面圆角 / Dock 布局 / 目标帧率，底部为自适应说明。
final class OutputSettingsController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var tableView: UITableView!

    private var connectMode = "手机连车机 Wi-Fi"
    private var carIP = "192.168.43.1"
    private var resolution = "兼容 · 800×448"
    private var roundedCorners = false
    private var dockLayout = "标准"
    private var frameRate = "自适应 30/60 FPS"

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
            ("车机画面", "自动适配读取车机尺寸，首次可能短暂重连。若车机上报 1908×672，自动适配会用 1904×672。自适应帧率静止 30 FPS、触控最高 60 FPS。", [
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
            pick(title: "画面尺寸", options: ["兼容 · 800×448", "标准 · 1280×720", "高清 · 1920×720", "自动适配"], current: resolution) { self.resolution = $0 }
        case "dock":
            pick(title: "Dock 布局", options: ["标准", "紧凑", "隐藏"], current: dockLayout) { self.dockLayout = $0 }
        case "fps":
            pick(title: "目标帧率", options: ["自适应 30/60 FPS", "固定 30 FPS", "固定 60 FPS"], current: frameRate) { self.frameRate = $0 }
        case "ip":
            editIP()
        default:
            break
        }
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

