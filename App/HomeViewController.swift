import UIKit
import ObjectiveC

/// 主页：像素级对齐参考包《My Carplay》真机主页（test-evidence/mycar-home*.png）。
///
/// 结构顺序与参考完全一致：车标 → 大标题 → 六张通道卡 → 设置入口。
/// 参考包车标为 FordVehicleDefault（福特），本项目替换为皇冠车标。
/// 骨架阶段真实会话链路未接，按钮/选择器仅作视觉与交互占位。
final class HomeViewController: UIViewController {

    // MARK: - 会话状态（本地占位）

    enum SessionState: Equatable {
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
            case .idle:       return Theme.stateIdle
            case .connecting: return Theme.stateConnect
            case .connected:  return Theme.stateOnline
            case .error:      return Theme.stateError
            }
        }
    }

    private var config: ReceiverConfiguration = ConfigStore.load()
    private var state: SessionState = .idle

    private var scrollView: UIScrollView!
    private var stack: UIStackView!
    private var mirrorButton: UIButton!
    private var mirrorModes: [UIButton] = []

    // MARK: - 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        view.overrideUserInterfaceStyle = .dark
        view.backgroundColor = Theme.background
        buildLayout()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    // MARK: - 布局

    private func buildLayout() {
        scrollView = UIScrollView(frame: view.bounds)
        scrollView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scrollView.showsVerticalScrollIndicator = false
        scrollView.contentInsetAdjustmentBehavior = .always
        view.addSubview(scrollView)

        stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = Theme.cardSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        scrollView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -28),
            stack.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor, constant: Theme.side),
            stack.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor, constant: -Theme.side),
            stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -Theme.side * 2)
        ])

        stack.addArrangedSubview(makeHeader())
        stack.addArrangedSubview(browserCard())
        stack.addArrangedSubview(carLifeCard())
        stack.addArrangedSubview(airPlayCard())
        stack.addArrangedSubview(carLinkCard())
        stack.addArrangedSubview(outputSoundCard())
        stack.addArrangedSubview(mirrorCard())
        stack.addArrangedSubview(settingsEntryCard())
    }

    // MARK: - 通用工厂

    private func makeCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.card
        card.layer.cornerRadius = Theme.cardRadius
        card.clipsToBounds = true
        return card
    }

    /// 统一的卡片内容容器：四边留白 + 垂直堆叠。
    private func wrap(_ views: [UIView], in card: UIView, spacing: CGFloat = 10) -> UIView {
        let col = UIStackView(arrangedSubviews: views)
        col.axis = .vertical
        col.spacing = spacing
        col.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(col)
        NSLayoutConstraint.activate([
            col.topAnchor.constraint(equalTo: card.topAnchor, constant: Theme.cardPadding),
            col.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -Theme.cardPadding),
            col.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: Theme.cardPadding),
            col.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -Theme.cardPadding)
        ])
        return card
    }

    private func cardTitle(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.cardTitle()
        label.textColor = Theme.textPrimary
        return label
    }

    private func subLabel(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.subText()
        label.textColor = Theme.textSecondary
        label.numberOfLines = 0
        return label
    }

    /// 下划线输入占位（参考卡内「车机 IP 地址」「中继 IPv4 地址」）。
    private func makeField(placeholder: String) -> UIView {
        let holder = UIView()
        let field = UITextField()
        field.isEnabled = false
        field.placeholder = placeholder
        field.textColor = Theme.textPrimary
        field.font = Theme.rowTitle()
        field.borderStyle = .none
        field.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(field)

        let line = UIView()
        line.backgroundColor = Theme.fieldLine
        line.translatesAutoresizingMaskIntoConstraints = false
        holder.addSubview(line)

        NSLayoutConstraint.activate([
            field.topAnchor.constraint(equalTo: holder.topAnchor, constant: 2),
            field.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            field.trailingAnchor.constraint(equalTo: holder.trailingAnchor),
            field.heightAnchor.constraint(equalToConstant: 26),
            line.topAnchor.constraint(equalTo: field.bottomAnchor, constant: 2),
            line.leadingAnchor.constraint(equalTo: holder.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: holder.trailingAnchor),
            line.heightAnchor.constraint(equalToConstant: 1),
            line.bottomAnchor.constraint(equalTo: holder.bottomAnchor)
        ])
        return holder
    }

    /// 卡片内灰色小按钮（复制 / 连接车机 / 重试 / 建立中继），左对齐自适应宽度。
    private func makeChip(title: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(Theme.textPrimary, for: .normal)
        button.titleLabel?.font = Theme.buttonTitle()
        button.backgroundColor = Theme.chip
        button.layer.cornerRadius = Theme.chipRadius
        button.contentEdgeInsets = UIEdgeInsets(top: 7, left: 13, bottom: 7, right: 13)
        button.tagAction = action
        button.addTarget(self, action: #selector(chipTapped(_:)), for: .touchUpInside)
        button.setContentHuggingPriority(.required, for: .horizontal)
        return button
    }

    /// 状态行（未连接 / 未选择设备）。
    private func makeStatus(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.subText()
        label.textColor = Theme.stateIdle
        return label
    }

    /// 把视图包成左对齐的行，避免被子视图拉伸。
    private func leftAligned(_ view: UIView) -> UIStackView {
        let row = UIStackView(arrangedSubviews: [view, UIView()])
        row.axis = .horizontal
        row.spacing = 0
        return row
    }

    // MARK: - 页头（车标 + 标题）

    private func makeHeader() -> UIView {
        let box = UIView()

        // 参考包此处为 FordVehicleDefault 福特车标，本项目换成皇冠。
        let emblem = UIImageView(image: UIImage(named: "CrownEmblem"))
        emblem.contentMode = .scaleAspectFit
        emblem.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(emblem)

        let title = UILabel()
        title.text = AppBrand.displayName
        title.font = Theme.titleHero()
        title.textColor = Theme.textPrimary

        let subtitle = UILabel()
        subtitle.text = "你的手机，畅享旅程。"
        subtitle.font = Theme.subText()
        subtitle.textColor = Theme.textSecondary

        let col = UIStackView(arrangedSubviews: [title, subtitle])
        col.axis = .vertical
        col.spacing = 6
        col.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(col)

        NSLayoutConstraint.activate([
            emblem.topAnchor.constraint(equalTo: box.topAnchor, constant: 4),
            emblem.centerXAnchor.constraint(equalTo: box.centerXAnchor),
            emblem.widthAnchor.constraint(equalToConstant: 104),
            emblem.heightAnchor.constraint(equalToConstant: 84),

            col.topAnchor.constraint(equalTo: emblem.bottomAnchor, constant: 14),
            col.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 4),
            col.trailingAnchor.constraint(equalTo: box.trailingAnchor),
            col.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -10)
        ])
        return box
    }

    // MARK: - 浏览器接收页

    private func browserCard() -> UIView {
        let title = cardTitle("浏览器接收页")
        let intro = subLabel("车机浏览器访问本机地址，即可查看镜像画面。")

        let address = UILabel()
        address.text = "http://10.0.0.1:\(config.httpPort ?? 9888)"
        address.font = Theme.rowTitle()
        address.textColor = Theme.textPrimary
        address.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let copy = makeChip(title: "复制") { [weak self] in
            UIPasteboard.general.string = address.text
            self?.presentToast("地址已复制")
        }
        let addressRow = UIStackView(arrangedSubviews: [address, copy])
        addressRow.axis = .horizontal
        addressRow.spacing = 12
        addressRow.alignment = .center

        let viewers = subLabel("观看人数：0")

        return wrap([title, intro, addressRow, viewers], in: makeCard())
    }

    // MARK: - 车机连接（CarLife）

    private func carLifeCard() -> UIView {
        let title = cardTitle("车机连接")
        let field = makeField(placeholder: "车机 IP 地址")
        let connect = makeChip(title: "连接车机") { [weak self] in
            self?.presentToast("「车机连接」通道待接入")
        }
        let status = makeStatus("未连接")
        return wrap([title, field, leftAligned(connect), status], in: makeCard())
    }

    // MARK: - AirPlay（实验）

    private func airPlayCard() -> UIView {
        let title = cardTitle("AirPlay 连接（实验）")

        let device = UILabel()
        device.text = "未选择设备"
        device.font = Theme.rowTitle()
        device.textColor = Theme.textPrimary

        let arrow = UIImageView(image: UIImage(systemName: "chevron.down"))
        arrow.tintColor = Theme.textSecondary
        arrow.contentMode = .scaleAspectFit
        arrow.translatesAutoresizingMaskIntoConstraints = false
        arrow.widthAnchor.constraint(equalToConstant: 12).isActive = true
        arrow.heightAnchor.constraint(equalToConstant: 12).isActive = true

        let retry = makeChip(title: "重试") { [weak self] in
            self?.presentToast("「AirPlay」通道待接入")
        }
        let row = UIStackView(arrangedSubviews: [device, UIView(), arrow, retry])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center

        let status = makeStatus("未选择设备")
        return wrap([title, row, status], in: makeCard())
    }

    // MARK: - CarLink 中继

    private func carLinkCard() -> UIView {
        let title = cardTitle("CarLink 中继")
        let field = makeField(placeholder: "中继 IPv4 地址")
        let relay = makeChip(title: "建立中继") { [weak self] in
            self?.presentToast("「CarLink 中继」通道待接入")
        }
        let status = makeStatus("未连接")
        return wrap([title, field, leftAligned(relay), status], in: makeCard())
    }

    // MARK: - 输出与声音

    private func outputSoundCard() -> UIView {
        let title = cardTitle("输出与声音")

        let toggle = UISwitch()
        toggle.onTintColor = Theme.stateOnline
        toggle.isOn = config.audioEnabled
        toggle.addTarget(self, action: #selector(soundToggled(_:)), for: .valueChanged)

        let port = UIButton(type: .system)
        port.setTitle("端口", for: .normal)
        port.setTitleColor(Theme.textPrimary, for: .normal)
        port.titleLabel?.font = Theme.rowTitle()
        let underline = UIView()
        underline.backgroundColor = Theme.fieldLine
        underline.translatesAutoresizingMaskIntoConstraints = false
        port.addSubview(underline)
        NSLayoutConstraint.activate([
            underline.leadingAnchor.constraint(equalTo: port.leadingAnchor),
            underline.trailingAnchor.constraint(equalTo: port.trailingAnchor),
            underline.bottomAnchor.constraint(equalTo: port.bottomAnchor),
            underline.heightAnchor.constraint(equalToConstant: 1)
        ])

        let row = UIStackView(arrangedSubviews: [UIView(), toggle, port])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center

        let route = subLabel("声音路由：本机扬声器 / 接收设备 / 随画面 Wi-Fi 传输")
        return wrap([title, row, route], in: makeCard())
    }

    @objc private func soundToggled(_ sender: UISwitch) {
        config.audioEnabled = sender.isOn
        ConfigStore.save(config)
    }

    // MARK: - 本机镜像

    private func mirrorCard() -> UIView {
        let title = cardTitle("本机镜像")

        let modeRow = UIStackView()
        modeRow.axis = .horizontal
        modeRow.spacing = 14
        modeRow.alignment = .center
        let modes = ["M.JPEG", "WebRTC", "RTSP"]
        for (index, mode) in modes.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle(mode, for: .normal)
            btn.titleLabel?.font = Theme.rowTitle()
            btn.setTitleColor(Theme.textPrimary, for: .normal)
            btn.tintColor = Theme.stateOnline
            btn.contentEdgeInsets = UIEdgeInsets(top: 2, left: 4, bottom: 2, right: 4)
            btn.addTarget(self, action: #selector(modeTapped(_:)), for: .touchUpInside)
            btn.tag = index
            modeRow.addArrangedSubview(btn)
            mirrorModes.append(btn)
        }
        modeRow.addArrangedSubview(UIView())
        refreshModeSelection(selected: 0)

        mirrorButton = UIButton(type: .system)
        mirrorButton.setTitle("开始投屏", for: .normal)
        mirrorButton.setTitleColor(Theme.textPrimary, for: .normal)
        mirrorButton.titleLabel?.font = Theme.buttonTitle()
        mirrorButton.backgroundColor = Theme.button
        mirrorButton.layer.cornerRadius = Theme.chipRadius
        mirrorButton.contentEdgeInsets = UIEdgeInsets(top: 8, left: 14, bottom: 8, right: 14)
        mirrorButton.addTarget(self, action: #selector(mirrorTapped), for: .touchUpInside)

        let note = subLabel("待机；首次使用需授予屏幕录制权限，触控回传需另开无障碍服务。")
        return wrap([title, modeRow, leftAligned(mirrorButton), note], in: makeCard(), spacing: 12)
    }

    /// 参考包单选为青绿圆环：选中为实心内嵌圆，未选为空心圆。
    private func refreshModeSelection(selected: Int) {
        let onImage = UIImage(systemName: "inset.filled.circle") ?? UIImage(systemName: "circle")
        let offImage = UIImage(systemName: "circle")
        for (index, btn) in mirrorModes.enumerated() {
            let isOn = index == selected
            btn.setImage(isOn ? onImage : offImage, for: .normal)
            btn.tintColor = isOn ? Theme.stateOnline : Theme.textSecondary
            btn.setTitleColor(isOn ? Theme.textPrimary : Theme.textSecondary, for: .normal)
            btn.imageEdgeInsets = UIEdgeInsets(top: 0, left: -2, bottom: 0, right: 4)
        }
    }

    @objc private func modeTapped(_ sender: UIButton) {
        refreshModeSelection(selected: sender.tag)
    }

    // MARK: - 设置入口

    private func settingsEntryCard() -> UIView {
        let row = makeRow(title: "输出设置 · 画面规格") { [weak self] in
            self?.navigationController?.pushViewController(SettingsPageController(), animated: true)
        }
        return wrap([row], in: makeCard(), spacing: 0)
    }

    // MARK: - 通用行

    private func makeRow(title: String, action: @escaping () -> Void) -> UIView {
        let row = UIView()

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.rowTitle()
        titleLabel.textColor = Theme.textPrimary

        let arrow = UIImageView(image: UIImage(systemName: "chevron.right"))
        arrow.tintColor = Theme.textSecondary
        arrow.contentMode = .scaleAspectFit
        arrow.translatesAutoresizingMaskIntoConstraints = false
        arrow.widthAnchor.constraint(equalToConstant: 7).isActive = true
        arrow.heightAnchor.constraint(equalToConstant: 12).isActive = true

        let h = UIStackView(arrangedSubviews: [titleLabel, UIView(), arrow])
        h.axis = .horizontal
        h.spacing = 8
        h.alignment = .center
        h.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(h)
        NSLayoutConstraint.activate([
            h.topAnchor.constraint(equalTo: row.topAnchor, constant: 6),
            h.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -6),
            h.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            h.trailingAnchor.constraint(equalTo: row.trailingAnchor)
        ])

        row.tagAction = action
        row.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(rowTapped(_:))))
        return row
    }

    // MARK: - 交互

    @objc private func chipTapped(_ sender: UIButton) {
        sender.tagAction?()
    }

    @objc private func rowTapped(_ gesture: UITapGestureRecognizer) {
        gesture.view?.tagAction?()
    }

    @objc private func mirrorTapped() {
        if state == .connected || state == .connecting {
            state = .idle
        } else {
            state = .connecting
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                guard let self = self else { return }
                self.state = .idle
                self.refreshMirrorButton()
            }
        }
        refreshMirrorButton()
    }

    private func refreshMirrorButton() {
        let active = state == .connected || state == .connecting
        mirrorButton.setTitle(active ? "停止投屏" : "开始投屏", for: .normal)
    }

    private func presentToast(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { alert.dismiss(animated: true) }
    }
}

// MARK: - 行动作关联

private extension UIView {
    private static var actionKey: UInt8 = 0
    var tagAction: (() -> Void)? {
        get { objc_getAssociatedObject(self, &Self.actionKey) as? () -> Void }
        set { objc_setAssociatedObject(self, &Self.actionKey, newValue, .OBJC_ASSOCIATION_COPY) }
    }
}
