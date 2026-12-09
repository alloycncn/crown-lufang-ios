import UIKit

/// 设置页控制器（程序式 UIKit，对齐参考包 SettingsPageController / SettingsSection / SettingsRow）。
///
/// 页面结构来自 `SettingsModel.referenceSections`；可回写项绑定到 `ReceiverConfiguration` 并经
/// `ConfigStore` 持久化，纯本地开关先存内存。私有接口（配对/证书/中继）接入点在 TODO 处标注。
class SettingsPageController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var tableView: UITableView!
    private let sections = SettingsModel.referenceSections

    /// 可持久化配置。
    private var config: ReceiverConfiguration = ConfigStore.load()
    /// 纯本地开关（骨架阶段不持久化）。
    private var localToggles: [String: Bool] = [
        "hardwareDecode": true,
        "pictureInPicture": true,
        "keepAliveLock": true,
        "experimental": false
    ]

    override func viewDidLoad() {
        super.viewDidLoad()
        view.overrideUserInterfaceStyle = .dark
        title = AppBrand.displayName + " · 设置"
        view.backgroundColor = Theme.background

        tableView = UITableView(frame: view.bounds, style: .insetGrouped)
        tableView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.separatorColor = Theme.divider
        view.addSubview(tableView)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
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
        cell.backgroundColor = Theme.card
        cell.contentView.backgroundColor = Theme.card
        cell.textLabel?.text = row.title
        cell.textLabel?.textColor = Theme.textPrimary
        cell.textLabel?.font = Theme.rowTitle()
        cell.detailTextLabel?.textColor = Theme.textSecondary
        cell.detailTextLabel?.font = Theme.subText()

        // 清理上一次复用残留的附件视图。
        cell.accessoryView = nil
        cell.accessoryType = .none

        switch row.kind {
        case .switch:
            let sw = UISwitch()
            sw.onTintColor = Theme.stateOnline
            sw.isOn = currentToggle(row.id)
            sw.addTarget(self, action: #selector(switchChanged(_:)), for: .valueChanged)
            sw.tag = rowTag(section: indexPath.section, row: indexPath.row)
            cell.accessoryView = sw

        case .picker:
            cell.detailTextLabel?.text = detailText(for: row)
            cell.accessoryType = .disclosureIndicator

        case .textField:
            cell.detailTextLabel?.text = detailText(for: row)

        case .button:
            cell.accessoryType = .disclosureIndicator

        case .info:
            cell.detailTextLabel?.text = detailText(for: row)

        case .stepper:
            let stepper = UIStepper()
            stepper.minimumValue = 1
            stepper.maximumValue = 165
            stepper.value = Double(config.channel)
            stepper.addTarget(self, action: #selector(stepperChanged(_:)), for: .valueChanged)
            cell.accessoryView = stepper
            cell.detailTextLabel?.text = "\(config.channel)"
        }
        return cell
    }

    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard let header = view as? UITableViewHeaderFooterView else { return }
        header.textLabel?.textColor = Theme.textSecondary
        header.textLabel?.font = Theme.subText()
    }

    // MARK: - UITableViewDelegate

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let row = sections[indexPath.section].rows[indexPath.row]

        switch row.kind {
        case .picker:
            presentPicker(for: row)
        case .textField:
            presentTextInput(for: row)
        case .button:
            if let action = row.action { handle(action: action) }
        default:
            break
        }
    }

    // MARK: - 当前取值展示

    private func detailText(for row: SettingRow) -> String? {
        switch row.id {
        case "output":          return config.output.title
        case "sound":           return config.sound.title
        case "resolution":      return resolutionTitle
        case "fps":             return "\(config.fps)"
        case "codec":           return config.codec.title
        case "performance":     return config.performance.title
        case "orientation":     return config.orientation.title
        case "aspectRatio":     return aspectRatioTitle
        case "iconSize":        return config.iconSize
        case "httpPort":        return config.httpPort.map { "\($0)" }
        case "httpsPort":       return config.httpsPort.map { "\($0)" }
        case "version":         return "\(AppBrand.displayName) 1.0.0 (1)"
        case "rootCertSHA":     return "未导入"
        default:                return row.value
        }
    }

    private var resolutionTitle: String {
        let options = ["480P", "720P", "1080P", "2K", "4K"]
        guard options.indices.contains(config.resolutionIndex) else { return options[1] }
        return options[config.resolutionIndex]
    }

    private var aspectRatioTitle: String {
        let options = ["16:9", "4:3", "1:1", "21:9"]
        guard options.indices.contains(config.aspectRatioIndex) else { return options[0] }
        return options[config.aspectRatioIndex]
    }

    private func currentToggle(_ id: String) -> Bool {
        if id == "wifiAudio" { return config.audioEnabled }
        return localToggles[id] ?? false
    }

    // MARK: - 控件交互

    @objc private func switchChanged(_ sender: UISwitch) {
        let (sectionIdx, rowIdx) = rowIndex(forTag: sender.tag)
        let row = sections[sectionIdx].rows[rowIdx]
        if row.id == "wifiAudio" {
            config.audioEnabled = sender.isOn
        } else {
            localToggles[row.id] = sender.isOn
        }
        ConfigStore.save(config)
    }

    @objc private func stepperChanged(_ sender: UIStepper) {
        config.channel = Int(sender.value)
        ConfigStore.save(config)
        tableView.reloadData()
    }

    private func presentPicker(for row: SettingRow) {
        let alert = UIAlertController(title: row.title, message: nil, preferredStyle: .actionSheet)
        for option in row.options ?? [] {
            alert.addAction(UIAlertAction(title: option, style: .default) { [weak self] _ in
                self?.applyPicker(row: row, option: option)
            })
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        present(alert, animated: true)
    }

    private func applyPicker(row: SettingRow, option: String) {
        switch row.id {
        case "output":
            if let output = ReceiverOutput.allCases.first(where: { $0.title == option }) {
                config.output = output
            }
        case "sound":
            if let sound = SoundOutput.allCases.first(where: { $0.title == option }) {
                config.sound = sound
            }
        case "resolution":
            let options = ["480P", "720P", "1080P", "2K", "4K"]
            config.resolutionIndex = options.firstIndex(of: option) ?? config.resolutionIndex
        case "fps":
            config.fps = Int(option) ?? config.fps
        case "codec":
            if let codec = VideoCodec.allCases.first(where: { $0.title == option }) {
                config.codec = codec
            }
        case "performance":
            if let perf = BrowserPerformance.allCases.first(where: { $0.title == option }) {
                config.performance = perf
            }
        case "orientation":
            if let orientation = Orientation.allCases.first(where: { $0.title == option }) {
                config.orientation = orientation
            }
        case "aspectRatio":
            let options = ["16:9", "4:3", "1:1", "21:9"]
            config.aspectRatioIndex = options.firstIndex(of: option) ?? config.aspectRatioIndex
        case "iconSize":
            config.iconSize = option
        default:
            break
        }
        ConfigStore.save(config)
        tableView.reloadData()
    }

    private func presentTextInput(for row: SettingRow) {
        let current = detailText(for: row)
        let alert = UIAlertController(title: row.title, message: nil, preferredStyle: .alert)
        alert.addTextField { field in
            field.text = current
            field.keyboardType = row.id.contains("Port") ? .numberPad : .default
        }
        alert.addAction(UIAlertAction(title: "取消", style: .cancel))
        alert.addAction(UIAlertAction(title: "确定", style: .default) { [weak self] _ in
            guard let self = self else { return }
            let text = alert.textFields?.first?.text?.trimmingCharacters(in: .whitespaces) ?? ""
            self.applyTextInput(row: row, text: text)
        })
        present(alert, animated: true)
    }

    private func applyTextInput(row: SettingRow, text: String) {
        switch row.id {
        case "httpPort":  config.httpPort = Int(text) ?? config.httpPort
        case "httpsPort": config.httpsPort = Int(text) ?? config.httpsPort
        case "domain":    config.domain = text.isEmpty ? nil : text
        default:          break
        }
        ConfigStore.save(config)
        tableView.reloadData()
    }

    // MARK: - 动作接入点

    /// 动作分发：各动作在此绑定到对应服务端方法，骨架阶段先留占位提示。
    private func handle(action: String) {
        // TODO: 把动作接到 CarWithin 会话/持久化/身份导入对应链路。
        let message: String
        switch action {
        case "add-wifi":        message = "添加 Wi-Fi（待接入）"
        case "edit-wifi":       message = "编辑当前预设（待接入）"
        case "read-wifi":       message = "读取当前 Wi-Fi（待接入）"
        case "import-p12":      message = "导入 P12 证书（待接入）"
        case "scan":            message = "扫描附近车辆（待接入）"
        case "pair-setup":      message = "建立本机配对（待接入）"
        case "delete-pair":      message = "删除本机配对记录（待接入）"
        case "view-log":        message = "查看日志（待接入）"
        case "view-stats":      message = "统计预览（待接入）"
        case "test-transport":  message = "测试本机传输能力（待接入）"
        case "open-github":     message = "GitHub 项目（待接入）"
        case "check-update":    message = "检查更新（待接入）"
        case "feedback":       message = "反馈与建议（待接入）"
        case "donate":          message = "支持致谢（待接入）"
        default:                message = "待接入"
        }
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { alert.dismiss(animated: true) }
    }

    // MARK: - 附件标签辅助

    private func rowTag(section: Int, row: Int) -> Int { section * 1000 + row }

    private func rowIndex(forTag tag: Int) -> (section: Int, row: Int) {
        (tag / 1000, tag % 1000)
    }
}

// MARK: - 枚举中文标题（供设置页展示与选择反向匹配）

extension VideoCodec {
    var title: String {
        switch self {
        case .h264: return "H.264"
        case .h265: return "H.265"
        case .jpeg: return "JPEG"
        }
    }
}

extension BrowserPerformance {
    var title: String {
        switch self {
        case .auto:     return "自动"
        case .quality:  return "质量优先"
        case .speed:    return "速度优先"
        }
    }
}

extension SoundOutput {
    var title: String {
        switch self {
        case .iphone:   return "由 iPhone 输出"
        case .receiver: return "由接收设备播放"
        case .wifi:     return "随画面传输（Wi-Fi）"
        }
    }
}

extension Orientation {
    var title: String {
        switch self {
        case .portrait:            return "竖屏"
        case .landscapeLeft:       return "横屏"
        case .landscapeRight:      return "横屏（右舵）"
        case .portraitUpsideDown:  return "倒置"
        }
    }
}
