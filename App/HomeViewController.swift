import UIKit
import ObjectiveC

/// 主页：对齐参考包 iPhone 真主页（test-evidence/app-home.png）。
/// 白顶栏（齿轮）→ 大标题 + 声明 → 深蓝状态卡 → 白卡（投屏输出 / Wi-Fi 预设）→ 白卡（车辆说明 + 连接参数）。
final class HomeViewController: UIViewController {

    enum SessionState: Equatable {
        case idle, connecting, connected, error

        var text: String {
            switch self {
            case .idle:       return "准备就绪"
            case .connecting: return "正在启动"
            case .connected:  return "已连接"
            case .error:      return "启动失败"
            }
        }
    }

    private var config: ReceiverConfiguration = ConfigStore.load()
    private var state: SessionState = .idle

    private var statusDot: UIView!
    private var statusLabel: UILabel!
    private var statusDetailLabel: UILabel?
    private var startButton: UIButton!
    private let startTitleTag = 900

    /// 输出卡里的 Wi-Fi 预设标题，保存预设后回来需要刷文案。
    private var wifiPresetLabel: UILabel?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        buildLayout()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handlePresetChanged),
            name: .wifiPresetChanged,
            object: nil)
    }

    @objc private func handlePresetChanged() {
        refreshWifiPreset()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        refreshWifiPreset()
    }

    private func refreshWifiPreset() {
        let name = WiFiPresetStore.displayName
        wifiPresetLabel?.text = name ?? "尚未设置 Wi-Fi 预设"
        wifiPresetLabel?.textColor = name == nil ? Theme.textPrimary : Theme.accent
    }

    private func buildLayout() {
        let statusBarBg = UIView()
        statusBarBg.backgroundColor = .white
        statusBarBg.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusBarBg)

        let topBar = makeTopBar()
        view.addSubview(topBar)

        let scroll = UIScrollView()
        scroll.showsVerticalScrollIndicator = false
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        NSLayoutConstraint.activate([
            statusBarBg.topAnchor.constraint(equalTo: view.topAnchor),
            statusBarBg.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            statusBarBg.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            statusBarBg.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),

            topBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.heightAnchor.constraint(equalToConstant: 52),

            scroll.topAnchor.constraint(equalTo: topBar.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = Theme.cardSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 14),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -32),
            stack.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor, constant: Theme.side),
            stack.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor, constant: -Theme.side),
            stack.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor, constant: -Theme.side * 2)
        ])

        stack.addArrangedSubview(makeHeader())
        stack.addArrangedSubview(makeStatusCard())
        stack.addArrangedSubview(makeOutputCard())
        stack.addArrangedSubview(makeVehicleCard())
    }

    private func makeTopBar() -> UIView {
        let bar = UIView()
        bar.backgroundColor = .white
        bar.translatesAutoresizingMaskIntoConstraints = false

        let gear = UIButton(type: .system)
        gear.setImage(UIImage(systemName: "gearshape.fill"), for: .normal)
        gear.tintColor = Theme.accent
        gear.translatesAutoresizingMaskIntoConstraints = false
        gear.addTarget(self, action: #selector(openSettings), for: .touchUpInside)
        bar.addSubview(gear)

        let hairline = UIView()
        hairline.backgroundColor = Theme.divider
        hairline.translatesAutoresizingMaskIntoConstraints = false
        bar.addSubview(hairline)

        NSLayoutConstraint.activate([
            bar.heightAnchor.constraint(equalToConstant: 52),
            gear.trailingAnchor.constraint(equalTo: bar.trailingAnchor, constant: -Theme.side),
            gear.bottomAnchor.constraint(equalTo: bar.bottomAnchor, constant: -14),
            gear.widthAnchor.constraint(equalToConstant: 26),
            gear.heightAnchor.constraint(equalToConstant: 26),

            hairline.leadingAnchor.constraint(equalTo: bar.leadingAnchor),
            hairline.trailingAnchor.constraint(equalTo: bar.trailingAnchor),
            hairline.bottomAnchor.constraint(equalTo: bar.bottomAnchor),
            hairline.heightAnchor.constraint(equalToConstant: 0.5)
        ])
        return bar
    }

    private func makeHeader() -> UIView {
        let box = UIView()

        let title = UILabel()
        title.text = AppBrand.displayName
        title.font = Theme.titleHero()
        title.textColor = Theme.textPrimary

        let tagline = UILabel()
        tagline.text = AppBrand.tagline
        tagline.font = Theme.subText()
        tagline.textColor = Theme.textPrimary
        tagline.numberOfLines = 0

        let col = UIStackView(arrangedSubviews: [title, tagline])
        col.axis = .vertical
        col.spacing = 6
        col.translatesAutoresizingMaskIntoConstraints = false
        box.addSubview(col)

        NSLayoutConstraint.activate([
            col.topAnchor.constraint(equalTo: box.topAnchor, constant: 8),
            col.bottomAnchor.constraint(equalTo: box.bottomAnchor),
            col.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 2),
            col.trailingAnchor.constraint(equalTo: box.trailingAnchor)
        ])
        return box
    }

    private func makeStatusCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.navy
        card.layer.cornerRadius = Theme.cardRadius
        card.clipsToBounds = true

        let caption = UILabel()
        caption.text = "连接状态"
        caption.font = Theme.bodyText()
        caption.textColor = Theme.textOnNavy

        let row = UIView()
        row.backgroundColor = Theme.navyRow
        row.layer.cornerRadius = 12
        row.translatesAutoresizingMaskIntoConstraints = false

        let dot = UIView()
        dot.backgroundColor = Theme.stateOnline
        dot.layer.cornerRadius = 4
        dot.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(dot)
        statusDot = dot

        let label = UILabel()
        label.text = state.text
        label.font = Theme.buttonTitle()
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(label)
        statusLabel = label

        NSLayoutConstraint.activate([
            row.heightAnchor.constraint(equalToConstant: 52),
            dot.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 16),
            dot.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            dot.widthAnchor.constraint(equalToConstant: 8),
            dot.heightAnchor.constraint(equalToConstant: 8),
            label.leadingAnchor.constraint(equalTo: dot.trailingAnchor, constant: 10),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: row.trailingAnchor, constant: -16)
        ])

        let detail = UILabel()
        detail.text = ""
        detail.font = Theme.bodyText()
        detail.textColor = Theme.textOnNavy
        detail.numberOfLines = 0
        statusDetailLabel = detail

        let button = UIButton(type: .system)
        button.backgroundColor = Theme.lightBlueButton
        button.layer.cornerRadius = 12
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(toggleSession), for: .touchUpInside)
        startButton = button

        let icon = UIImageView(image: UIImage(systemName: "play.fill"))
        icon.tintColor = Theme.navy
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false

        let buttonTitle = UILabel()
        buttonTitle.text = "启动本机 CarPlay"
        buttonTitle.font = Theme.buttonTitle()
        buttonTitle.textColor = Theme.navy
        buttonTitle.tag = startTitleTag
        buttonTitle.translatesAutoresizingMaskIntoConstraints = false

        button.addSubview(icon)
        button.addSubview(buttonTitle)

        NSLayoutConstraint.activate([
            button.heightAnchor.constraint(equalToConstant: 54),
            icon.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 15),
            icon.heightAnchor.constraint(equalToConstant: 17),
            buttonTitle.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            buttonTitle.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 10),
            buttonTitle.trailingAnchor.constraint(lessThanOrEqualTo: button.trailingAnchor, constant: -14),
            buttonTitle.centerXAnchor.constraint(equalTo: button.centerXAnchor, constant: 12)
        ])

        let col = UIStackView(arrangedSubviews: [caption, row, detail, button])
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

    private func makeOutputCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.card
        card.layer.cornerRadius = Theme.cardRadius
        card.clipsToBounds = true

        let outputRow = UIView()
        outputRow.tagAction = { [weak self] in self?.openOutputPicker() }
        outputRow.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapRow(_:))))

        let outIcon = UIImageView(image: UIImage(systemName: "arrow.up.forward.square"))
        outIcon.tintColor = Theme.accent
        outIcon.contentMode = .scaleAspectFit
        outIcon.translatesAutoresizingMaskIntoConstraints = false

        let outTitle = UILabel()
        outTitle.text = AppBrand.vehicleName
        outTitle.font = Theme.cardTitle()
        outTitle.textColor = Theme.accent

        let outSub = UILabel()
        outSub.text = "投屏输出"
        outSub.font = Theme.subText()
        outSub.textColor = Theme.accent

        let outText = UIStackView(arrangedSubviews: [outTitle, outSub])
        outText.axis = .vertical
        outText.spacing = 2
        outText.translatesAutoresizingMaskIntoConstraints = false

        outputRow.addSubview(outIcon)
        outputRow.addSubview(outText)
        NSLayoutConstraint.activate([
            outIcon.leadingAnchor.constraint(equalTo: outputRow.leadingAnchor),
            outIcon.topAnchor.constraint(equalTo: outputRow.topAnchor, constant: 2),
            outIcon.widthAnchor.constraint(equalToConstant: 24),
            outIcon.heightAnchor.constraint(equalToConstant: 24),
            outText.leadingAnchor.constraint(equalTo: outIcon.trailingAnchor, constant: 14),
            outText.topAnchor.constraint(equalTo: outputRow.topAnchor),
            outText.trailingAnchor.constraint(lessThanOrEqualTo: outputRow.trailingAnchor),
            outText.bottomAnchor.constraint(equalTo: outputRow.bottomAnchor)
        ])

        let line = UIView()
        line.backgroundColor = Theme.divider
        line.translatesAutoresizingMaskIntoConstraints = false

        let noPreset = UILabel()
        noPreset.text = WiFiPresetStore.displayName ?? "尚未设置 Wi-Fi 预设"
        noPreset.font = Theme.cardTitle()
        noPreset.textColor = WiFiPresetStore.displayName == nil ? Theme.textPrimary : Theme.accent
        noPreset.translatesAutoresizingMaskIntoConstraints = false
        wifiPresetLabel = noPreset
        noPreset.tagAction = { [weak self] in self?.openAddWiFi() }
        noPreset.isUserInteractionEnabled = true
        noPreset.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapRow(_:))))

        let wifiIcon = UIImageView(image: UIImage(systemName: "wifi"))
        wifiIcon.tintColor = Theme.accent
        wifiIcon.contentMode = .scaleAspectFit
        wifiIcon.translatesAutoresizingMaskIntoConstraints = false

        let wifiText = UILabel()
        wifiText.text = "先加入车机或接收设备所在的 Wi-Fi，再选择同名预设。"
        wifiText.font = Theme.bodyText()
        wifiText.textColor = Theme.textSecondary
        wifiText.numberOfLines = 0
        wifiText.translatesAutoresizingMaskIntoConstraints = false

        let wifiRow = UIView()
        wifiRow.tagAction = { [weak self] in self?.openAddWiFi() }
        wifiRow.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapRow(_:))))
        wifiRow.addSubview(wifiIcon)
        wifiRow.addSubview(wifiText)
        NSLayoutConstraint.activate([
            wifiIcon.leadingAnchor.constraint(equalTo: wifiRow.leadingAnchor),
            wifiIcon.topAnchor.constraint(equalTo: wifiRow.topAnchor, constant: 2),
            wifiIcon.widthAnchor.constraint(equalToConstant: 22),
            wifiIcon.heightAnchor.constraint(equalToConstant: 20),
            wifiText.leadingAnchor.constraint(equalTo: wifiIcon.trailingAnchor, constant: 16),
            wifiText.topAnchor.constraint(equalTo: wifiRow.topAnchor),
            wifiText.trailingAnchor.constraint(equalTo: wifiRow.trailingAnchor),
            wifiText.bottomAnchor.constraint(equalTo: wifiRow.bottomAnchor)
        ])

        let col = UIStackView(arrangedSubviews: [outputRow, line, noPreset, wifiRow])
        col.axis = .vertical
        col.spacing = 14
        col.setCustomSpacing(16, after: outputRow)
        col.setCustomSpacing(16, after: line)
        col.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(col)

        NSLayoutConstraint.activate([
            line.heightAnchor.constraint(equalToConstant: 0.5),
            col.topAnchor.constraint(equalTo: card.topAnchor, constant: Theme.cardPadding),
            col.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -Theme.cardPadding),
            col.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: Theme.cardPadding),
            col.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -Theme.cardPadding)
        ])
        return card
    }

    private func makeVehicleCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.card
        card.layer.cornerRadius = Theme.cardRadius
        card.clipsToBounds = true

        let crown = UIImageView(image: UIImage(named: "crown-emblem-blue"))
        crown.contentMode = .scaleAspectFit
        crown.translatesAutoresizingMaskIntoConstraints = false

        let name = UILabel()
        name.text = AppBrand.vehicleName
        name.font = Theme.cardTitle()
        name.textColor = Theme.textPrimary
        name.translatesAutoresizingMaskIntoConstraints = false

        let titleRow = UIView()
        titleRow.addSubview(crown)
        titleRow.addSubview(name)
        NSLayoutConstraint.activate([
            crown.leadingAnchor.constraint(equalTo: titleRow.leadingAnchor),
            crown.centerYAnchor.constraint(equalTo: titleRow.centerYAnchor),
            crown.widthAnchor.constraint(equalToConstant: 26),
            crown.heightAnchor.constraint(equalToConstant: 22),
            name.leadingAnchor.constraint(equalTo: crown.trailingAnchor, constant: 12),
            name.centerYAnchor.constraint(equalTo: titleRow.centerYAnchor),
            name.trailingAnchor.constraint(lessThanOrEqualTo: titleRow.trailingAnchor),
            titleRow.heightAnchor.constraint(equalToConstant: 26)
        ])

        let body = UILabel()
        body.text = "让 iPhone 加入车机 Wi-Fi，打开车机原厂无线亿联，再启动本机 CarPlay。"
        body.font = Theme.bodyText()
        body.textColor = Theme.textPrimary
        body.numberOfLines = 0

        let hint = UILabel()
        hint.text = "等待启动 CarPlay"
        hint.font = Theme.subText()
        hint.textColor = Theme.textSecondary

        let button = UIButton(type: .system)
        button.backgroundColor = Theme.paleBlueButton
        button.layer.cornerRadius = 12
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(openOutputSettings), for: .touchUpInside)

        let btnIcon = UIImageView(image: UIImage(systemName: "slider.horizontal.3"))
        btnIcon.tintColor = Theme.accent
        btnIcon.contentMode = .scaleAspectFit
        btnIcon.translatesAutoresizingMaskIntoConstraints = false

        let btnTitle = UILabel()
        btnTitle.text = "车机连接参数"
        btnTitle.font = Theme.buttonTitle()
        btnTitle.textColor = Theme.accent
        btnTitle.translatesAutoresizingMaskIntoConstraints = false

        button.addSubview(btnIcon)
        button.addSubview(btnTitle)
        NSLayoutConstraint.activate([
            button.heightAnchor.constraint(equalToConstant: 46),
            btnIcon.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            btnIcon.widthAnchor.constraint(equalToConstant: 20),
            btnIcon.heightAnchor.constraint(equalToConstant: 16),
            btnTitle.centerYAnchor.constraint(equalTo: button.centerYAnchor),
            btnTitle.leadingAnchor.constraint(equalTo: btnIcon.trailingAnchor, constant: 8),
            btnTitle.centerXAnchor.constraint(equalTo: button.centerXAnchor, constant: 14)
        ])

        let col = UIStackView(arrangedSubviews: [titleRow, body, hint, button])
        col.axis = .vertical
        col.spacing = 12
        col.setCustomSpacing(10, after: body)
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

    @objc private func toggleSession() {
        let server = MirrorServer.shared
        switch state {
        case .idle:
            state = .connecting
            refreshStatus()
            statusDetailLabel?.text = "正在启动监听与屏幕采集"
            server.onState = { [weak self] running, text in
                guard let self = self else { return }
                self.state = running ? .connected : .idle
                self.refreshStatus()
                self.statusDetailLabel?.text = text
                if running, !(self.presentedViewController is CarPlayHomeController) {
                    let cp = CarPlayHomeController()
                    self.present(cp, animated: true)
                }
            }
            server.onTouch = { x, y, action in
                DispatchQueue.main.async {
                    CarPlayHomeController.shared?.remoteTouch(x, y, action)
                }
            }
            server.start()
        case .connecting:
            break
        case .connected, .error:
            server.stop()
            state = .idle
            refreshStatus()
            statusDetailLabel?.text = "已停止"
        }
    }

    private func refreshStatus() {
        statusLabel.text = state.text
        switch state {
        case .idle:       statusDot.backgroundColor = Theme.stateOnline
        case .connecting: statusDot.backgroundColor = UIColor.systemOrange
        case .connected:  statusDot.backgroundColor = UIColor.systemGreen
        case .error:      statusDot.backgroundColor = UIColor.systemRed
        }
        let title = state == .connected ? "停止本机 CarPlay" : "启动本机 CarPlay"
        if let label = startButton.viewWithTag(startTitleTag) as? UILabel {
            label.text = title
        }
    }

    @objc private func tapRow(_ gesture: UITapGestureRecognizer) {
        gesture.view?.tagAction?()
    }

    @objc private func openSettings() {
        let nav = UINavigationController(rootViewController: SettingsPageController())
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }

    private func openOutputPicker() {
        let nav = UINavigationController(rootViewController: OutputPickerController())
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }

    private func openAddWiFi() {
        let nav = UINavigationController(rootViewController: AddWiFiController())
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }

    @objc private func openOutputSettings() {
        let nav = UINavigationController(rootViewController: OutputSettingsController())
        nav.modalPresentationStyle = .pageSheet
        present(nav, animated: true)
    }
}

private var rowActionKey: UInt8 = 0

extension UIView {
    /// 为任意视图挂一个点击动作（用于卡片内的自定义行）。
    var tagAction: (() -> Void)? {
        get { objc_getAssociatedObject(self, &rowActionKey) as? () -> Void }
        set { objc_setAssociatedObject(self, &rowActionKey, newValue, .OBJC_ASSOCIATION_COPY) }
    }
}
