import UIKit

/// 添加 Wi-Fi 页：对齐参考包 app-addwifi.png（instand grouped 表单）。
/// 四行：Wi-Fi 名称 / 密码 / 开放网络（无密码） / 兼容信道，底部一段说明。
/// 参考包没有「保存」按钮：返回即自动保存，同名网络覆盖原预设。
final class AddWiFiController: UIViewController, UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate {

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    private let nameField = UITextField()
    private let passwordField = UITextField()
    private let openSwitch = UISwitch()
    private var channel: Int = WiFiPreset.defaultChannel

    private let channelLabel = UILabel()

    private var didSave = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "添加 Wi-Fi"

        // 从主页以模态打开时没有返回链路，给一个右上「完成」。
        if navigationController?.viewControllers.first === self {
            navigationItem.rightBarButtonItem = UIBarButtonItem(
                title: "完成", style: .done, target: self, action: #selector(closeSelf))
        }

        loadExisting()

        tableView.backgroundColor = Theme.background
        tableView.separatorColor = Theme.divider
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 16, bottom: 0, right: 16)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.keyboardDismissMode = .interactive
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        configureFields()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        save()
    }

    // MARK: - 数据准备

    private func loadExisting() {
        guard let preset = WiFiPresetStore.current else { return }
        nameField.text = preset.name
        passwordField.text = preset.password
        openSwitch.isOn = preset.isOpen
        channel = preset.channel
    }

    private func configureFields() {
        nameField.textAlignment = .right
        nameField.font = Theme.rowTitle()
        nameField.textColor = Theme.textPrimary
        nameField.placeholder = "车机或接收设备名称"
        nameField.returnKeyType = .next
        nameField.delegate = self
        nameField.addTarget(self, action: #selector(nameChanged), for: .editingChanged)

        passwordField.textAlignment = .right
        passwordField.font = Theme.rowTitle()
        passwordField.textColor = Theme.textPrimary
        passwordField.placeholder = "开放网络留空"
        passwordField.isSecureTextEntry = false
        passwordField.returnKeyType = .done
        passwordField.delegate = self

        openSwitch.onTintColor = UIColor.systemGreen
        openSwitch.addTarget(self, action: #selector(openChanged), for: .valueChanged)

        channelLabel.font = Theme.rowTitle()
        channelLabel.textColor = Theme.textSecondary
        channelLabel.text = "\(channel)"
    }

    // MARK: - 保存

    private func save() {
        guard !didSave else { return }
        didSave = true
        let name = (nameField.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        let preset = WiFiPreset(
            name: name,
            password: openSwitch.isOn ? "" : (passwordField.text ?? ""),
            isOpen: openSwitch.isOn,
            channel: channel)
        WiFiPresetStore.current = preset
        NotificationCenter.default.post(name: .wifiPresetChanged, object: nil)
    }

    @objc private func nameChanged() {
        didSave = false
    }

    @objc private func closeSelf() {
        save()
        dismiss(animated: true)
    }

    @objc private func openChanged() {
        let open = openSwitch.isOn
        passwordField.isEnabled = !open
        passwordField.text = open ? "" : passwordField.text
        passwordField.textColor = open ? Theme.textSecondary : Theme.textPrimary
    }

    // MARK: - 表格

    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 4 }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        "返回自动保存。同名网络会更新原预设，兼容信道通常保持 36。"
    }

    func tableView(_ tableView: UITableView, willDisplayFooterView view: UIView, forSection section: Int) {
        guard let footer = view as? UITableViewHeaderFooterView else { return }
        footer.textLabel?.textColor = Theme.textSecondary
        footer.textLabel?.font = .systemFont(ofSize: 13)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch indexPath.row {
        case 0:
            return makeFieldRow(title: "Wi-Fi 名称", field: nameField)
        case 1:
            return makeFieldRow(title: "密码", field: passwordField)
        case 2:
            return makeFieldRow(title: "开放网络（无密码）", field: openSwitch)
        default:
            let cell = UITableViewCell(style: .value1, reuseIdentifier: nil)
            cell.textLabel?.text = "兼容信道"
            cell.textLabel?.font = Theme.rowTitle()
            cell.textLabel?.textColor = Theme.textPrimary
            cell.detailTextLabel?.text = "\(channel)"
            cell.detailTextLabel?.font = Theme.rowTitle()
            cell.detailTextLabel?.textColor = Theme.textSecondary
            cell.accessoryType = .disclosureIndicator
            cell.backgroundColor = .white
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        guard indexPath.row == 3 else { return }
        let sheet = UIAlertController(title: "兼容信道", message: nil, preferredStyle: .actionSheet)
        for value in [36, 40, 44, 48, 149, 153, 157, 161] {
            let mark = value == channel ? "✓ " : ""
            sheet.addAction(UIAlertAction(title: "\(mark)\(value)", style: .default) { [weak self] _ in
                guard let self = self else { return }
                self.channel = value
                self.channelLabel.text = "\(value)"
                self.tableView.reloadRows(at: [IndexPath(row: 3, section: 0)], with: .none)
            })
        }
        sheet.addAction(UIAlertAction(title: "取消", style: .cancel))
        present(sheet, animated: true)
    }

    // MARK: - 单元构造

    private func makeFieldRow(title: String, field: UIView) -> UITableViewCell {
        let cell = UITableViewCell(style: .default, reuseIdentifier: nil)
        cell.selectionStyle = .none
        cell.backgroundColor = .white

        let label = UILabel()
        label.text = title
        label.font = Theme.rowTitle()
        label.textColor = Theme.textPrimary
        label.translatesAutoresizingMaskIntoConstraints = false

        field.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(label)
        cell.contentView.addSubview(field)

        var constraints: [NSLayoutConstraint] = [
            label.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor, constant: 16),
            label.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor),
            field.centerYAnchor.constraint(equalTo: cell.contentView.centerYAnchor),
            field.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor, constant: -16),
            field.leadingAnchor.constraint(greaterThanOrEqualTo: label.trailingAnchor, constant: 12),
            cell.contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 50)
        ]
        if let textField = field as? UITextField {
            constraints.append(textField.widthAnchor.constraint(equalToConstant: 190))
        }
        if let toggle = field as? UISwitch {
            constraints.append(label.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -12))
        }
        NSLayoutConstraint.activate(constraints)
        return cell
    }

    // MARK: - UITextFieldDelegate

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === nameField {
            passwordField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}
