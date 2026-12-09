import UIKit
import ObjectiveC

/// 主页：深色卡片式布局，对齐参考包《My Carplay》真机主页（test-evidence/mycar-home*.png）。
///
/// 结构：页头大标题 → 状态卡 → 主操作按钮 → 车机连接卡 → 输出设置卡。
/// 本期会话链路为本地占位，私有 CarPlay / 媒体会话接入点在 TODO 处标注。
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
    private let cards = SettingsModel.homeCards
    private var state: SessionState = .idle

    private var scrollView: UIScrollView!
    private var stack: UIStackView!

    // 状态卡引用，便于刷新。
    private var stateDot: UIView!
    private var stateLabel: UILabel!
    private var stateDetail: UILabel!
    private var primaryButton: UIButton!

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
        stack.addArrangedSubview(makeStatusCard())
        stack.addArrangedSubview(makePrimaryButton())
        stack.addArrangedSubview(makeConnectionsCard())
        stack.addArrangedSubview(makeSettingsCard())
    }

    /// 生成一张标准深色卡片容器。
    private func makeCard() -> UIView {
        let card = UIView()
        card.backgroundColor = Theme.card
        card.layer.cornerRadius = Theme.cardRadius
        card.clipsToBounds = true
        return card
    }

    // MARK: 页头

    private func makeHeader() -> UIView {
        let box = UIView()
        let title = UILabel()
        title.text = AppBrand.displayName
        title.font = Theme.titleHero()
        title.textColor = Theme.textPrimary

        let subtitle = UILabel()
        subtitle.text = "\(AppBrand.brand) · 手机投屏，畅享旅程"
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

    // MARK: 状态卡

    private func makeStatusCard() -> UIView {
        let card = makeCard()

        stateDot = UIView()
        stateDot.layer.cornerRadius = 6
        stateDot.backgroundColor = state.color

        stateLabel = UILabel()
        stateLabel.font = .systemFont(ofSize: 16, weight: .semibold)
        stateLabel.textColor = state.color
        stateLabel.text = state.text

        let statusRow = UIStackView(arrangedSubviews: [stateDot, stateLabel])
        statusRow.axis = .horizontal
        statusRow.spacing = 10
        statusRow.alignment = .center

        stateDetail = UILabel()
        stateDetail.font = Theme.subText()
        stateDetail.textColor = Theme.textSecondary
        stateDetail.text = "输出：\(config.output.title) · \(config.fps) fps"

        let col = UIStackView(arrangedSubviews: [statusRow, stateDetail])
        col.axis = .vertical
        col.spacing = 10
        col.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(col)

        NSLayoutConstraint.activate([
            col.topAnchor.constraint(equalTo: card.topAnchor, constant: Theme.cardPadding),
            col.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -Theme.cardPadding),
            col.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: Theme.cardPadding),
            col.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -Theme.cardPadding),
            stateDot.widthAnchor.constraint(equalToConstant: 12),
            stateDot.heightAnchor.constraint(equalToConstant: 12)
        ])
        return card
    }

    // MARK: 主操作按钮

    private func makePrimaryButton() -> UIButton {
        let button = UIButton(type: .system)
        button.titleLabel?.font = Theme.buttonTitle()
        button.setTitleColor(Theme.textPrimary, for: .normal)
        button.backgroundColor = Theme.button
        button.layer.cornerRadius = 12
        button.contentEdgeInsets = UIEdgeInsets(top: 14, left: 18, bottom: 14, right: 18)
        button.addTarget(self, action: #selector(primaryTapped), for: .touchUpInside)
        primaryButton = button
        refreshPrimaryTitle()
        return button
    }

    private func refreshPrimaryTitle() {
        let active = state == .connected || state == .connecting
        primaryButton.setTitle(active ? "停止投屏" : "启动投屏", for: .normal)
    }

    // MARK: 连接卡

    private func makeConnectionsCard() -> UIView {
        let card = makeCard()
        let title = UILabel()
        title.text = "车机连接"
        title.font = Theme.cardTitle()
        title.textColor = Theme.textPrimary

        let rows = UIStackView()
        rows.axis = .vertical
        rows.spacing = 0

        for (index, cardItem) in cards.enumerated() {
            let row = makeRow(title: cardItem.title, detail: "未连接", showArrow: true) { [weak self] in
                self?.presentToast("「\(cardItem.title)」通道待接入")
            }
            rows.addArrangedSubview(row)
            if index != cards.count - 1 {
                rows.addArrangedSubview(makeDivider())
            }
        }

        let col = UIStackView(arrangedSubviews: [title, rows])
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

    // MARK: 设置卡

    private func makeSettingsCard() -> UIView {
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

    // MARK: 通用行

    /// 一行：左标题、右侧副文案 + 箭头。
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
        arrow.contentMode = .scaleAspectFit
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

    private func makeDivider() -> UIView {
        let line = UIView()
        line.backgroundColor = Theme.divider
        line.translatesAutoresizingMaskIntoConstraints = false
        line.heightAnchor.constraint(equalToConstant: 0.5).isActive = true
        return line
    }

    // MARK: - 交互

    @objc private func rowTapped(_ gesture: UITapGestureRecognizer) {
        gesture.view?.tagAction?()
    }

    @objc private func primaryTapped() {
        toggleSession()
    }

    private func toggleSession() {
        if state == .connected || state == .connecting {
            state = .idle
        } else {
            state = .connecting
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { [weak self] in
                guard let self = self else { return }
                // 骨架阶段：连接中回落到未连接；真实链路就绪后改为已连接/出错。
                self.state = .idle
                self.refreshState()
            }
        }
        refreshState()
    }

    private func refreshState() {
        stateLabel.text = state.text
        stateLabel.textColor = state.color
        stateDot.backgroundColor = state.color
        refreshPrimaryTitle()
    }

    private func presentToast(_ message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        present(alert, animated: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { alert.dismiss(animated: true) }
    }
}

// MARK: - 行动作关联

private extension UIView {
    /// 绑定到行视图的点击闭包（配合 rowTapped 手势）。
    private static var actionKey: UInt8 = 0
    var tagAction: (() -> Void)? {
        get { objc_getAssociatedObject(self, &Self.actionKey) as? () -> Void }
        set { objc_setAssociatedObject(self, &Self.actionKey, newValue, .OBJC_ASSOCIATION_COPY) }
    }
}
