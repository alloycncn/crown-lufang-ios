import UIKit
import ObjectiveC

/// 主页：对齐参考包《My Carplay》真机主页（test-evidence/mycar-home*.png）。
///
/// 每张连接通道为一张独立深色卡片，卡内含输入占位、操作按钮与连接状态；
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
            stack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24),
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

    /// 只读下划线输入占位（骨架阶段不可编辑）。
    private func makeField(placeholder: String) -> UITextField {
        let field = UITextField()
        field.isEnabled = false
        field.placeholder = placeholder
        field.textColor = Theme.textSecondary
        field.font = Theme.rowTitle()
        field.borderStyle = .none
        let line = UIView()
        line.backgroundColor = Theme.divider
        line.translatesAutoresizingMaskIntoConstraints = false
        field.addSubview(line)
        NSLayoutConstraint.activate([
            line.leadingAnchor.constraint(equalTo: field.leadingAnchor),
            line.trailingAnchor.constraint(equalTo: field.trailingAnchor),
            line.bottomAnchor.constraint(equalTo: field.bottomAnchor, constant: -2),
            line.heightAnchor.constraint(equalToConstant: 0.5)
        ])
        return field
    }

    /// 卡片内小按钮（复制 / 连接 / 重试 / 建立中继）。
    private func makeChip(title: String, action: @escaping () -> Void) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title, for: .normal)
        button.setTitleColor(Theme.textPrimary, for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 15, weight: .semibold)
        button.backgroundColor = Theme.chip
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(top: 9, left: 14, bottom: 9, right: 14)
        button.tagAction = action
        button.addTarget(self, action: #selector(chipTapped(_:)), for: .touchUpInside)
        return button
    }

    private func makeStatus(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = Theme.subText()
        label.textColor = Theme.stateIdle
        return label
    }

    // MARK: - 页头

    private func makeHeader() -> UIView {
        let box = UIView()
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
            col.topAnchor.constraint(equalTo: box.topAnchor, constant: 4),
            col.bottomAnchor.constraint(equalTo: box.bottomAnchor, constant: -4),
            col.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: Theme.side),
            col.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -Theme.side)
        ])
        return box
    }

    // MARK: - 浏览器接收页

    private func browserCard() -> UIView {
        let card = makeCard()

        let title = cardTitle("浏览器接收页")
        let intro = subLabel("车机浏览器访问本机地址，即可查看镜像画面。")

        let address = UILabel()
        address.text = "http://192.168.1.10:9888"
        address.font = Theme.rowTitle()
        address.textColor = Theme.textPrimary

        let copy = makeChip(title: "复制") { [weak self] in
            self?.presentToast("地址已复制")
        }
        let addressRow = UIStackView(arrangedSubviews: [address, copy])
        addressRow.axis = .horizontal
        addressRow.spacing = 12
        addressRow.alignment = .center

        let viewers = subLabel("观看人数：0")

        let col = UIStackView(arrangedSubviews: [title, intro, addressRow, viewers])
        col.axis = .vertical
        col.spacing = 12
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

    // MARK: - 车机连接（CarLife）

    private func carLifeCard() -> UIView {
        let card = makeCard()
        let title = cardTitle("车机连接")
        let field = makeField(placeholder: "车机 IP 地址")
        let connect = makeChip(title: "连接车机") { [weak self] in
            self?.presentToast("「车机连接」通道待接入")
        }
        let status = makeStatus("未连接")

        let col = UIStackView(arrangedSubviews: [title, field, connect, status])
        col.axis = .vertical
        col.spacing = 12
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

    // MARK: - AirPlay（实验）

    private func airPlayCard() -> UIView {
        let card = makeCard()
        let title = cardTitle("AirPlay 连接（实验）")

        let device = UILabel()
        device.text = "未选择设备"
        device.font = Theme.rowTitle()
        device.textColor = Theme.textPrimary
        let arrow = UIImageView(image: UIImage(systemName: "chevron.down"))
        arrow.tintColor = Theme.textSecondary
        arrow.translatesAutoresizingMaskIntoConstraints = false
        arrow.widthAnchor.constraint(equalToConstant: 14).isActive = true
        arrow.heightAnchor.constraint(equalToConstant: 14).isActive = true

        let pickerRow = UIStackView(arrangedSubviews: [device, arrow])
        pickerRow.axis = .horizontal
        pickerRow.spacing = 10
        pickerRow.alignment = .center

        let retry = makeChip(title: "重试") { [weak self] in
            self?.presentToast("「AirPlay」通道待接入")
        }
        let actionRow = UIStackView(arrangedSubviews: [pickerRow, retry])
        actionRow.axis = .horizontal
        actionRow.spacing = 12
        actionRow.alignment = .center

        let status = makeStatus("未选择设备")

        let col = UIStackView(arrangedSubviews: [title, actionRow, status])
        col.axis = .vertical
        col.spacing = 12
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

    // MARK: - CarLink 中继

    private func carLinkCard() -> UIView {
        let card = makeCard()
        let title = cardTitle("CarLink 中继")
        let field = makeField(placeholder: "中继 IPv4 地址")
        let relay = makeChip(title: "建立中继") { [weak self] in
            self?.presentToast("「CarLink 中继」通道待接入")
        }
        let status = makeStatus("未连接")

        let col = UIStackView(arrangedSubviews: [title, field, relay, status])
        col.axis = .vertical
        col.spacing = 12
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

    // MARK: - 输出与声音

    private func outputSoundCard() -> UIView {
        let card = makeCard()
        let title = cardTitle("输出与声音")

        let toggle = UISwitch()
        toggle.onTintColor = Theme.stateOnline
        toggle.isOn = config.audioEnabled

        let portLink = UIButton(type: .system)
        portLink.setTitle("端口", for: .normal)
        portLink.setTitleColor(Theme.textSecondary, for: .normal)
        portLink.titleLabel?.font = Theme.rowTitle()
        let topRow = UIStackView(arrangedSubviews: [toggle, portLink])
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 12

        let route = subLabel("声音路由：本机扬声器 / 接收设备 / 随画面 Wi-Fi 传输")

        let col = UIStackView(arrangedSubviews: [topRow, route])
        col.axis = .vertical
        col.spacing = 12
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

    // MARK: - 本机镜像

    private func mirrorCard() -> UIView {
        let card = makeCard()
        let title = cardTitle("本机镜像")

        let modes = ["M.JPEG", "WebRTC", "RTSP"]
        let modeRow = UIStackView()
        modeRow.axis = .horizontal
        modeRow.spacing = 16
        for (index, mode) in modes.enumerated() {
            let btn = UIButton(type: .system)
            btn.setTitle("●  \(mode)", for: .normal)
            btn.setTitleColor(index == 0 ? Theme.accent : Theme.textSecondary, for: .normal)
            btn.titleLabel?.font = Theme.rowTitle()
            modeRow.addArrangedSubview(btn)
        }

        mirrorButton = UIButton(type: .system)
        mirrorButton.setTitle("开始投屏", for: .normal)
        mirrorButton.setTitleColor(Theme.textPrimary, for: .normal)
        mirrorButton.titleLabel?.font = Theme.buttonTitle()
        mirrorButton.backgroundColor = Theme.button
        mirrorButton.layer.cornerRadius = 12
        mirrorButton.contentEdgeInsets = UIEdgeInsets(top: 14, left: 18, bottom: 14, right: 18)
        mirrorButton.addTarget(self, action: #selector(mirrorTapped), for: .touchUpInside)

        let note = subLabel("待机；首次使用需授予屏幕录制权限，触控回传需另开无障碍服务。")

        let col = UIStackView(arrangedSubviews: [title, modeRow, mirrorButton, note])
        col.axis = .vertical
        col.spacing = 14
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

    // MARK: - 设置入口

    private func settingsEntryCard() -> UIView {
        let row = makeRow(title: "输出设置 · 画面规格", detail: nil, showArrow: true) { [weak self] in
            self?.navigationController?.pushViewController(SettingsPageController(), animated: true)
        }
        let card = makeCard()
        row.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(row)
        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: card.topAnchor, constant: Theme.cardPadding),
            row.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -Theme.cardPadding),
            row.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: Theme.cardPadding),
            row.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -Theme.cardPadding)
        ])
        return card
    }

    // MARK: - 通用行

    private func makeRow(title: String, detail: String?, showArrow: Bool, action: @escaping () -> Void) -> UIView {
        let row = UIView()

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = Theme.rowTitle()
        titleLabel.textColor = Theme.textPrimary

        let detailLabel = UILabel()
        detailLabel.font = Theme.subText()
        detailLabel.textColor = Theme.textSecondary
        detailLabel.text = detail

        let arrow = UIImageView(image: UIImage(systemName: "chevron.right"))
        arrow.tintColor = Theme.textSecondary
        arrow.translatesAutoresizingMaskIntoConstraints = false
        arrow.widthAnchor.constraint(equalToConstant: 8).isActive = true
        arrow.heightAnchor.constraint(equalToConstant: 13).isActive = true
        arrow.isHidden = !showArrow

        let right = UIStackView(arrangedSubviews: [detailLabel, arrow])
        right.axis = .horizontal
        right.spacing = 8
        right.alignment = .center

        let h = UIStackView(arrangedSubviews: [titleLabel, right])
        h.axis = .horizontal
        h.spacing = 12
        h.alignment = .center
        h.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(h)
        NSLayoutConstraint.activate([
            h.topAnchor.constraint(equalTo: row.topAnchor, constant: 14),
            h.bottomAnchor.constraint(equalTo: row.bottomAnchor, constant: -14),
            h.leadingAnchor.constraint(equalTo: row.leadingAnchor),
            h.trailingAnchor.constraint(equalTo: row.trailingAnchor)
        ])

        row.tagAction = action
        let tap = UITapGestureRecognizer(target: self, action: #selector(rowTapped(_:)))
        row.addGestureRecognizer(tap)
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
