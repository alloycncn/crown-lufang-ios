import UIKit

// MARK: - 应用模型

struct CarAppItem {
    enum Kind {
        case external   // 跳系统 App（会中断 App 内录屏）
        case phone      // 拨号
        case voice      // 语音助手说明
        case settings   // 本 App 设置
        case screenOff  // 手动息屏
    }

    let key: String
    var title: String
    var symbol: String
    var color: UIColor
    var kind: Kind
}

// MARK: - 单个图标

final class CarAppButton: UIControl {

    private let iconBox = UIView()
    private let iconView = UIImageView()
    private let titleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        iconBox.layer.cornerRadius = 14
        iconBox.layer.cornerCurve = .continuous
        iconBox.translatesAutoresizingMaskIntoConstraints = false
        iconBox.isUserInteractionEnabled = false
        addSubview(iconBox)

        iconView.contentMode = .scaleAspectFit
        iconView.tintColor = .white
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconBox.addSubview(iconView)

        titleLabel.font = .systemFont(ofSize: 12, weight: .medium)
        titleLabel.textColor = .white
        titleLabel.textAlignment = .center
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.isUserInteractionEnabled = false
        addSubview(titleLabel)

        NSLayoutConstraint.activate([
            iconBox.topAnchor.constraint(equalTo: topAnchor, constant: 2),
            iconBox.centerXAnchor.constraint(equalTo: centerXAnchor),
            iconBox.widthAnchor.constraint(equalTo: iconBox.heightAnchor),
            iconBox.heightAnchor.constraint(equalTo: heightAnchor, multiplier: 0.6),

            iconView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            iconView.widthAnchor.constraint(equalTo: iconBox.widthAnchor, multiplier: 0.5),
            iconView.heightAnchor.constraint(equalTo: iconBox.heightAnchor, multiplier: 0.5),

            titleLabel.topAnchor.constraint(equalTo: iconBox.bottomAnchor, constant: 5),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    required init?(coder: NSCoder) { fatalError() }

    func configure(_ item: CarAppItem) {
        titleLabel.text = item.title
        iconView.image = UIImage(systemName: item.symbol)
        iconBox.backgroundColor = item.color
    }

    func setJiggle(_ on: Bool) {
        layer.removeAnimation(forKey: "jiggle")
        guard on else { return }
        let a = CABasicAnimation(keyPath: "transform.rotation.z")
        a.fromValue = -0.022
        a.toValue = 0.022
        a.duration = 0.13
        a.autoreverses = true
        a.repeatCount = .greatestFiniteMagnitude
        layer.add(a, forKey: "jiggle")
    }

    override var isHighlighted: Bool {
        didSet {
            UIView.animate(withDuration: 0.1) {
                self.alpha = self.isHighlighted ? 0.6 : 1
            }
        }
    }
}

// MARK: - 单页

final class CarPlayPageCell: UICollectionViewCell {

    static let reuseID = "CarPlayPageCell"

    var onTap: ((Int) -> Void)?
    var onEdited: (() -> Void)?

    private(set) var items: [CarAppItem] = []
    private var buttons: [CarAppButton] = []
    private var columns = 4
    private var rows = 2
    private var editing = false
    private var dragSource: CarAppButton?
    private var dragOffset: CGPoint = .zero
    private let editLongPress = UILongPressGestureRecognizer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        contentView.backgroundColor = .clear
        editLongPress.minimumPressDuration = 0.6
        editLongPress.addTarget(self, action: #selector(handleLongPress(_:)))
        contentView.addGestureRecognizer(editLongPress)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        layoutButtons(animated: false)
    }

    func configure(items: [CarAppItem], columns: Int, rows: Int) {
        let shapeChanged = columns != self.columns || rows != self.rows
        self.columns = columns
        self.rows = rows
        let sameKeys = items.map { $0.key } == self.items.map { $0.key }
        self.items = items
        if shapeChanged || !sameKeys || buttons.isEmpty {
            rebuildButtons()
        } else {
            for (i, b) in buttons.enumerated() where i < items.count {
                b.configure(items[i])
                b.tag = i
            }
        }
        layoutButtons(animated: false)
    }

    private func rebuildButtons() {
        let need = columns * rows
        if buttons.count != need {
            buttons.forEach { $0.removeFromSuperview() }
            buttons.removeAll()
            for _ in 0..<need {
                let b = CarAppButton()
                b.addTarget(self, action: #selector(tapped(_:)), for: .touchUpInside)
                contentView.addSubview(b)
                buttons.append(b)
            }
        }
        for (i, b) in buttons.enumerated() {
            if i < items.count {
                b.isHidden = false
                b.tag = i
                b.configure(items[i])
            } else {
                b.isHidden = true
            }
            b.setJiggle(editing && !b.isHidden)
        }
    }

    private func layoutButtons(animated: Bool) {
        guard !buttons.isEmpty, columns > 0, rows > 0 else { return }
        let w = contentView.bounds.width / CGFloat(columns)
        let h = contentView.bounds.height / CGFloat(rows)
        let block: () -> Void = {
            for (i, b) in self.buttons.enumerated() {
                let r = i / self.columns
                let c = i % self.columns
                b.frame = CGRect(x: CGFloat(c) * w, y: CGFloat(r) * h, width: w, height: h)
            }
        }
        if animated {
            UIView.animate(withDuration: 0.2, animations: block)
        } else {
            block()
        }
    }

    @objc private func tapped(_ sender: CarAppButton) {
        if editing {
            setEditing(false)
            return
        }
        let i = sender.tag
        guard i < items.count else { return }
        onTap?(i)
    }

    // MARK: 编辑 / 排序

    func setEditing(_ on: Bool) {
        editing = on
        for b in buttons where !b.isHidden {
            b.setJiggle(on)
        }
    }

    @objc private func handleLongPress(_ g: UILongPressGestureRecognizer) {
        let p = g.location(in: contentView)

        switch g.state {
        case .began:
            if !editing {
                setEditing(true)
                onEdited?()
                return
            }
            guard let btn = button(at: p) else { return }
            dragSource = btn
            dragOffset = CGPoint(x: btn.center.x - p.x, y: btn.center.y - p.y)
            contentView.bringSubviewToFront(btn)
            UIView.animate(withDuration: 0.12) {
                btn.transform = CGAffineTransform(scaleX: 1.12, y: 1.12)
                btn.alpha = 0.92
            }
        case .changed:
            guard let btn = dragSource else { return }
            btn.center = CGPoint(x: p.x + dragOffset.x, y: p.y + dragOffset.y)
        case .ended, .cancelled:
            guard let btn = dragSource else { return }
            dragSource = nil
            UIView.animate(withDuration: 0.16) {
                btn.transform = .identity
                btn.alpha = 1
            }
            let target = slotIndex(nearest: p)
            let from = btn.tag
            if target != from, target < items.count, from < items.count {
                let moved = items.remove(at: from)
                items.insert(moved, at: target)
                for (i, b) in buttons.enumerated() where i < items.count {
                    b.tag = i
                    b.configure(items[i])
                }
                layoutButtons(animated: true)
                onEdited?()
            } else {
                layoutButtons(animated: true)
            }
        default:
            break
        }
    }

    private func button(at point: CGPoint) -> CarAppButton? {
        buttons.first { !$0.isHidden && $0.frame.insetBy(dx: -8, dy: -8).contains(point) }
    }

    private func slotIndex(nearest point: CGPoint) -> Int {
        var best = 0
        var bestDist = CGFloat.greatestFiniteMagnitude
        for (i, b) in buttons.enumerated() where !b.isHidden {
            let dx = b.frame.midX - point.x
            let dy = b.frame.midY - point.y
            let d = dx * dx + dy * dy
            if d < bestDist {
                bestDist = d
                best = i
            }
        }
        return best
    }
}

// MARK: - CarPlay 主界面

final class CarPlayHomeController: UIViewController {

    static var shared: CarPlayHomeController?

    var onExit: (() -> Void)?

    private var items: [CarAppItem] = CarPlayHomeController.loadItems()
    private var pages: [[CarAppItem]] = []

    private let clockLabel = UILabel()
    private let batteryLabel = UILabel()
    private let pageDots = UIPageControl()
    private let collection: UICollectionView
    private let blackout = UIView()
    private let hintLabel = UILabel()

    private var columns = 4
    private var rows = 2
    private var idleTimer: Timer?
    private var isBlackout = false
    private var savedBrightness: CGFloat = -1

    private var remoteStart: CGPoint?
    private var remoteLast: CGPoint?

    // MARK: 数据

    private static let catalog: [CarAppItem] = [
        CarAppItem(key: "map", title: "地图", symbol: "map.fill", color: UIColor(red: 0.20, green: 0.68, blue: 0.36, alpha: 1), kind: .external),
        CarAppItem(key: "music", title: "音乐", symbol: "music.note", color: UIColor(red: 0.92, green: 0.26, blue: 0.36, alpha: 1), kind: .external),
        CarAppItem(key: "phone", title: "电话", symbol: "phone.fill", color: UIColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1), kind: .phone),
        CarAppItem(key: "message", title: "信息", symbol: "message.fill", color: UIColor(red: 0.20, green: 0.72, blue: 0.42, alpha: 1), kind: .external),
        CarAppItem(key: "podcast", title: "播客", symbol: "mic.fill", color: UIColor(red: 0.60, green: 0.32, blue: 0.86, alpha: 1), kind: .external),
        CarAppItem(key: "book", title: "有声书", symbol: "book.fill", color: UIColor(red: 0.95, green: 0.55, blue: 0.20, alpha: 1), kind: .external),
        CarAppItem(key: "radio", title: "收音机", symbol: "dot.radiowaves.left.and.right", color: UIColor(red: 0.18, green: 0.52, blue: 0.90, alpha: 1), kind: .external),
        CarAppItem(key: "voice", title: "语音", symbol: "waveform", color: UIColor(red: 0.32, green: 0.60, blue: 0.95, alpha: 1), kind: .voice),
        CarAppItem(key: "settings", title: "设置", symbol: "gearshape.fill", color: UIColor(red: 0.42, green: 0.44, blue: 0.50, alpha: 1), kind: .settings),
        CarAppItem(key: "screenoff", title: "息屏", symbol: "moon.fill", color: UIColor(red: 0.24, green: 0.26, blue: 0.32, alpha: 1), kind: .screenOff)
    ]

    /// 读取用户上次排序，缺的图标补到末尾
    private static func loadItems() -> [CarAppItem] {
        let saved = UserDefaults.standard.stringArray(forKey: "cp.order") ?? []
        var result: [CarAppItem] = []
        for key in saved {
            if let hit = catalog.first(where: { $0.key == key }), !result.contains(where: { $0.key == key }) {
                result.append(hit)
            }
        }
        for item in catalog where !result.contains(where: { $0.key == item.key }) {
            result.append(item)
        }
        return result
    }

    private static func makeLayout() -> UICollectionViewFlowLayout {
        let l = UICollectionViewFlowLayout()
        l.scrollDirection = .horizontal
        l.minimumLineSpacing = 0
        l.minimumInteritemSpacing = 0
        l.sectionInset = .zero
        return l
    }

    init() {
        collection = UICollectionView(frame: .zero, collectionViewLayout: CarPlayHomeController.makeLayout())
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .fullScreen
    }

    required init?(coder: NSCoder) { fatalError() }

    // MARK: 生命周期

    override func viewDidLoad() {
        super.viewDidLoad()
        CarPlayHomeController.shared = self
        view.backgroundColor = UIColor(red: 0.05, green: 0.05, blue: 0.06, alpha: 1)
        UIDevice.current.isBatteryMonitoringEnabled = true
        buildUI()
        repaginate()
        startClock()
        resetIdleTimer()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        UIApplication.shared.isIdleTimerDisabled = true
        if savedBrightness < 0 { savedBrightness = UIScreen.main.brightness }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if #available(iOS 16.0, *) {
            view.window?.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: .landscapeRight))
            setNeedsUpdateOfSupportedInterfaceOrientations()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        idleTimer?.invalidate()
        if savedBrightness >= 0 {
            UIScreen.main.brightness = savedBrightness
            savedBrightness = -1
        }
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if isBeingDismissed, CarPlayHomeController.shared === self {
            CarPlayHomeController.shared = nil
        }
    }

    deinit {
        UIApplication.shared.isIdleTimerDisabled = false
    }

    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .allButUpsideDown }
    override var prefersStatusBarHidden: Bool { true }

    // MARK: UI

    private func buildUI() {
        clockLabel.font = .monospacedDigitSystemFont(ofSize: 15, weight: .semibold)
        clockLabel.textColor = .white
        clockLabel.translatesAutoresizingMaskIntoConstraints = false

        batteryLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        batteryLabel.textColor = .white.withAlphaComponent(0.85)
        batteryLabel.text = "●●●"
        batteryLabel.translatesAutoresizingMaskIntoConstraints = false

        let backBtn = UIButton(type: .system)
        backBtn.setImage(UIImage(systemName: "chevron.left"), for: .normal)
        backBtn.tintColor = .white.withAlphaComponent(0.7)
        backBtn.translatesAutoresizingMaskIntoConstraints = false
        backBtn.addTarget(self, action: #selector(exitTapped), for: .touchUpInside)

        view.addSubview(clockLabel)
        view.addSubview(batteryLabel)
        view.addSubview(backBtn)

        collection.backgroundColor = .clear
        collection.isPagingEnabled = true
        collection.showsHorizontalScrollIndicator = false
        collection.dataSource = self
        collection.delegate = self
        collection.register(CarPlayPageCell.self, forCellWithReuseIdentifier: CarPlayPageCell.reuseID)
        collection.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(collection)

        pageDots.numberOfPages = 1
        pageDots.currentPageIndicatorTintColor = .white
        pageDots.pageIndicatorTintColor = .white.withAlphaComponent(0.28)
        pageDots.isUserInteractionEnabled = false
        pageDots.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pageDots)

        let phoneBtn = bottomButton(symbol: "phone.fill", action: #selector(phoneTapped))
        let voiceBtn = bottomButton(symbol: "waveform", action: #selector(voiceTapped))
        let homeBtn = bottomButton(symbol: "circle.grid.2x2.fill", action: #selector(homeTapped))

        hintLabel.font = .systemFont(ofSize: 12)
        hintLabel.textColor = .white.withAlphaComponent(0.5)
        hintLabel.textAlignment = .center
        hintLabel.text = "长按图标进入编辑，可拖动排序"
        hintLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(hintLabel)

        blackout.backgroundColor = .black
        blackout.alpha = 0
        blackout.isUserInteractionEnabled = false
        blackout.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(blackout)

        NSLayoutConstraint.activate([
            backBtn.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 14),
            backBtn.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 6),
            backBtn.widthAnchor.constraint(equalToConstant: 30),
            backBtn.heightAnchor.constraint(equalToConstant: 30),

            clockLabel.centerYAnchor.constraint(equalTo: backBtn.centerYAnchor),
            clockLabel.leadingAnchor.constraint(equalTo: backBtn.trailingAnchor, constant: 8),

            batteryLabel.centerYAnchor.constraint(equalTo: backBtn.centerYAnchor),
            batteryLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),

            collection.topAnchor.constraint(equalTo: backBtn.bottomAnchor, constant: 6),
            collection.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            collection.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collection.bottomAnchor.constraint(equalTo: pageDots.topAnchor, constant: -4),

            pageDots.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            pageDots.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -50),

            hintLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            hintLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -2),

            phoneBtn.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -20),
            phoneBtn.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -4),
            phoneBtn.widthAnchor.constraint(equalToConstant: 44),
            phoneBtn.heightAnchor.constraint(equalToConstant: 44),

            voiceBtn.trailingAnchor.constraint(equalTo: phoneBtn.leadingAnchor, constant: -14),
            voiceBtn.centerYAnchor.constraint(equalTo: phoneBtn.centerYAnchor),
            voiceBtn.widthAnchor.constraint(equalToConstant: 44),
            voiceBtn.heightAnchor.constraint(equalToConstant: 44),

            homeBtn.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 20),
            homeBtn.centerYAnchor.constraint(equalTo: phoneBtn.centerYAnchor),
            homeBtn.widthAnchor.constraint(equalToConstant: 44),
            homeBtn.heightAnchor.constraint(equalToConstant: 44),

            blackout.topAnchor.constraint(equalTo: view.topAnchor),
            blackout.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            blackout.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            blackout.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }

    private func bottomButton(symbol: String, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        b.setImage(UIImage(systemName: symbol), for: .normal)
        b.tintColor = .white.withAlphaComponent(0.8)
        b.translatesAutoresizingMaskIntoConstraints = false
        b.addTarget(self, action: action, for: .touchUpInside)
        view.addSubview(b)
        return b
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        let wide = view.bounds.width > view.bounds.height
        let newColumns = wide ? 4 : 3
        let newRows = wide ? 2 : 3
        if newColumns != columns || newRows != rows {
            columns = newColumns
            rows = newRows
            repaginate()
        }
        if let layout = collection.collectionViewLayout as? UICollectionViewFlowLayout {
            if layout.itemSize != collection.bounds.size, collection.bounds.size.width > 0 {
                layout.itemSize = collection.bounds.size
                layout.invalidateLayout()
            }
        }
    }

    private func repaginate() {
        let perPage = max(columns * rows, 1)
        var result: [[CarAppItem]] = []
        var i = 0
        while i < items.count {
            let end = min(i + perPage, items.count)
            result.append(Array(items[i..<end]))
            i = end
        }
        pages = result.isEmpty ? [[]] : result
        pageDots.numberOfPages = pages.count
        pageDots.currentPage = 0
        collection.reloadData()
    }

    // MARK: 时钟

    private func startClock() {
        updateClock()
        Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in
            self?.updateClock()
        }
    }

    private func updateClock() {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "HH:mm"
        clockLabel.text = f.string(from: Date())
        let level = UIDevice.current.batteryLevel
        if level >= 0 {
            batteryLabel.text = "●●●  \(Int(level * 100))%"
        }
    }

    // MARK: 息屏

    private func resetIdleTimer() {
        idleTimer?.invalidate()
        idleTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { [weak self] _ in
            self?.enterBlackout()
        }
    }

    private func enterBlackout() {
        guard !isBlackout else { return }
        isBlackout = true
        UIScreen.main.brightness = 0.02
        UIView.animate(withDuration: 0.45) { self.blackout.alpha = 1 }
    }

    private func leaveBlackout() {
        guard isBlackout else { return }
        isBlackout = false
        UIScreen.main.brightness = 0.6
        UIView.animate(withDuration: 0.22) { self.blackout.alpha = 0 }
        resetIdleTimer()
    }

    // MARK: 动作

    @objc private func exitTapped() {
        dismiss(animated: true) { [weak self] in
            self?.onExit?()
        }
    }

    @objc private func phoneTapped() { openPhone() }

    @objc private func voiceTapped() {
        let a = UIAlertController(
            title: "语音",
            message: "第三方 App 无法接管 Siri。请长按手机侧键，或直接说“嘿 Siri”。",
            preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default))
        present(a, animated: true)
    }

    @objc private func homeTapped() {
        collection.setContentOffset(.zero, animated: true)
        pageDots.currentPage = 0
    }

    private func openPhone() {
        let a = UIAlertController(
            title: "电话",
            message: "将跳到系统拨号界面，通话音频走车机蓝牙；此时投屏会中断。",
            preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "取消", style: .cancel))
        a.addAction(UIAlertAction(title: "继续", style: .default) { _ in
            if let url = URL(string: "tel://"), UIApplication.shared.canOpenURL(url) {
                UIApplication.shared.open(url)
            }
        })
        present(a, animated: true)
    }

    private func openExternal(_ item: CarAppItem) {
        let a = UIAlertController(
            title: item.title,
            message: "iOS 只允许录制本 App 自己的画面，切到别的 App 后投屏会自动停止。",
            preferredStyle: .alert)
        a.addAction(UIAlertAction(title: "好", style: .default))
        present(a, animated: true)
    }

    private func perform(_ item: CarAppItem) {
        switch item.kind {
        case .external: openExternal(item)
        case .phone: openPhone()
        case .voice: voiceTapped()
        case .settings:
            let a = UIAlertController(title: "设置", message: "请在手机端主页进入设置。", preferredStyle: .alert)
            a.addAction(UIAlertAction(title: "好", style: .default))
            present(a, animated: true)
        case .screenOff: enterBlackout()
        }
    }

    // MARK: 车机触摸回传

    /// 归一化坐标（0~1，相对画面内容区）
    func remoteTouch(_ nx: CGFloat, _ ny: CGFloat, _ action: String) {
        if isBlackout {
            leaveBlackout()
            return
        }
        resetIdleTimer()

        let pt = CGPoint(x: nx * view.bounds.width, y: ny * view.bounds.height)

        switch action {
        case "down":
            remoteStart = pt
            remoteLast = pt
        case "move":
            if let last = remoteLast {
                let dx = pt.x - last.x
                if abs(dx) > 1, dx.isFinite {
                    var off = collection.contentOffset
                    off.x -= dx
                    let maxX = max(0, collection.contentSize.width - collection.bounds.width)
                    off.x = max(0, min(off.x, maxX))
                    collection.contentOffset = off
                }
            }
            remoteLast = pt
        case "up":
            if let start = remoteStart {
                let ddx = pt.x - start.x
                let ddy = pt.y - start.y
                if ddx * ddx + ddy * ddy < 24 * 24 {
                    handleRemoteTap(at: pt)
                }
            }
            remoteStart = nil
            remoteLast = nil
            snapToPage()
        default:
            break
        }
    }

    private func handleRemoteTap(at pt: CGPoint) {
        let hit = view.hitTest(pt, with: nil)
        if let btn = hit as? CarAppButton {
            var node: UIView? = btn.superview
            while let n = node, !(n is CarPlayPageCell) { node = n.superview }
            if let cell = node as? CarPlayPageCell {
                cell.setEditing(false)
                let pageWidth = max(collection.bounds.width, 1)
                let page = Int(round(collection.contentOffset.x / pageWidth))
                let global = page * (columns * rows) + btn.tag
                if global >= 0, global < items.count { perform(items[global]) }
                return
            }
        }
        if let control = hit as? UIControl {
            control.sendActions(for: .touchUpInside)
            return
        }
        for case let cell as CarPlayPageCell in collection.visibleCells {
            cell.setEditing(false)
        }
    }

    private func snapToPage() {
        let pageWidth = max(collection.bounds.width, 1)
        let page = max(0, min(Int(round(collection.contentOffset.x / pageWidth)), pages.count - 1))
        pageDots.currentPage = page
        collection.setContentOffset(CGPoint(x: CGFloat(page) * pageWidth, y: 0), animated: true)
    }
}

// MARK: - 数据源

extension CarPlayHomeController: UICollectionViewDataSource, UICollectionViewDelegate {

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        pages.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: CarPlayPageCell.reuseID, for: indexPath) as! CarPlayPageCell
        cell.configure(items: pages[indexPath.item], columns: columns, rows: rows)
        cell.onTap = { [weak self] localIndex in
            guard let self = self else { return }
            let global = indexPath.item * (self.columns * self.rows) + localIndex
            guard global >= 0, global < self.items.count else { return }
            self.perform(self.items[global])
        }
        cell.onEdited = { [weak self] in
            self?.syncOrderFromPages()
        }
        return cell
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        let pageWidth = max(scrollView.bounds.width, 1)
        let page = Int(round(scrollView.contentOffset.x / pageWidth))
        pageDots.currentPage = max(0, min(page, pages.count - 1))
    }

    /// 编辑后的顺序回写并持久化
    private func syncOrderFromPages() {
        var flat: [CarAppItem] = []
        for (i, _) in pages.enumerated() {
            if let cell = collection.cellForItem(at: IndexPath(item: i, section: 0)) as? CarPlayPageCell {
                pages[i] = cell.items
                flat.append(contentsOf: cell.items)
            } else {
                flat.append(contentsOf: pages[i])
            }
        }
        if !flat.isEmpty {
            items = flat
            UserDefaults.standard.set(flat.map { $0.key }, forKey: "cp.order")
        }
    }
}
