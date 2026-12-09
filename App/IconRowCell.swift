import UIKit

/// 设置列表通用行：左侧蓝色圆角方块图标 + 标题（可带第二行说明）+ 右侧详情 / 开关 / 箭头 / 勾选。
/// 对齐参考包 app-settings.png、app-output.png、app-outputset.png 的行样式。
final class IconRowCell: UITableViewCell {

    private let iconBox = UIView()
    private let symbolView = UIImageView()
    private let crownView = UIImageView()
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let detailLabel = UILabel()
    private let chevron = UIImageView()
    private let toggleSwitch = UISwitch()
    private let pickerHint = UIImageView()
    private let checkView = UIImageView()
    private let textStack = UIStackView()

    var onToggle: ((Bool) -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .white
        contentView.backgroundColor = .white
        build()
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func build() {
        iconBox.backgroundColor = Theme.accent
        iconBox.layer.cornerRadius = 7
        iconBox.clipsToBounds = true
        iconBox.translatesAutoresizingMaskIntoConstraints = false

        symbolView.tintColor = .white
        symbolView.contentMode = .scaleAspectFit
        symbolView.translatesAutoresizingMaskIntoConstraints = false
        iconBox.addSubview(symbolView)

        crownView.contentMode = .scaleAspectFit
        crownView.translatesAutoresizingMaskIntoConstraints = false
        iconBox.addSubview(crownView)

        titleLabel.font = Theme.rowTitle()
        titleLabel.textColor = Theme.textPrimary

        subtitleLabel.font = Theme.subText()
        subtitleLabel.textColor = Theme.textSecondary
        subtitleLabel.numberOfLines = 2

        textStack.axis = .vertical
        textStack.spacing = 2
        textStack.alignment = .leading
        textStack.translatesAutoresizingMaskIntoConstraints = false
        textStack.addArrangedSubview(titleLabel)
        textStack.addArrangedSubview(subtitleLabel)

        detailLabel.font = Theme.rowTitle()
        detailLabel.textColor = Theme.textSecondary
        detailLabel.textAlignment = .right
        detailLabel.setContentHuggingPriority(.required, for: .horizontal)
        detailLabel.setContentCompressionResistancePriority(.required, for: .horizontal)
        detailLabel.translatesAutoresizingMaskIntoConstraints = false

        chevron.image = UIImage(systemName: "chevron.right")
        chevron.tintColor = UIColor(white: 0.78, alpha: 1)
        chevron.contentMode = .scaleAspectFit
        chevron.translatesAutoresizingMaskIntoConstraints = false

        pickerHint.image = UIImage(systemName: "chevron.up.chevron.down")
        pickerHint.tintColor = Theme.textSecondary
        pickerHint.contentMode = .scaleAspectFit
        pickerHint.translatesAutoresizingMaskIntoConstraints = false

        toggleSwitch.onTintColor = UIColor(red: 0.20, green: 0.78, blue: 0.35, alpha: 1)
        toggleSwitch.addTarget(self, action: #selector(switchChanged), for: .valueChanged)
        toggleSwitch.translatesAutoresizingMaskIntoConstraints = false

        checkView.image = UIImage(systemName: "checkmark")
        checkView.tintColor = Theme.accent
        checkView.contentMode = .scaleAspectFit
        checkView.translatesAutoresizingMaskIntoConstraints = false

        [iconBox, textStack, detailLabel, chevron, pickerHint, toggleSwitch, checkView].forEach(contentView.addSubview)

        let detailLeading = detailLabel.leadingAnchor.constraint(greaterThanOrEqualTo: textStack.trailingAnchor, constant: 8)
        detailLeading.priority = .defaultHigh

        NSLayoutConstraint.activate([
            iconBox.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            iconBox.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            iconBox.widthAnchor.constraint(equalToConstant: 30),
            iconBox.heightAnchor.constraint(equalToConstant: 30),

            symbolView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            symbolView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            symbolView.widthAnchor.constraint(equalToConstant: 18),
            symbolView.heightAnchor.constraint(equalToConstant: 18),

            crownView.centerXAnchor.constraint(equalTo: iconBox.centerXAnchor),
            crownView.centerYAnchor.constraint(equalTo: iconBox.centerYAnchor),
            crownView.widthAnchor.constraint(equalToConstant: 19),
            crownView.heightAnchor.constraint(equalToConstant: 15),

            textStack.leadingAnchor.constraint(equalTo: iconBox.trailingAnchor, constant: 14),
            textStack.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            textStack.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: 10),
            textStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -10),

            detailLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            detailLeading,

            chevron.leadingAnchor.constraint(equalTo: detailLabel.trailingAnchor, constant: 7),
            chevron.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            chevron.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            chevron.widthAnchor.constraint(equalToConstant: 7),
            chevron.heightAnchor.constraint(equalToConstant: 12),

            pickerHint.leadingAnchor.constraint(equalTo: detailLabel.trailingAnchor, constant: 6),
            pickerHint.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            pickerHint.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            pickerHint.widthAnchor.constraint(equalToConstant: 11),
            pickerHint.heightAnchor.constraint(equalToConstant: 16),

            toggleSwitch.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            toggleSwitch.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            toggleSwitch.leadingAnchor.constraint(greaterThanOrEqualTo: textStack.trailingAnchor, constant: 8),

            checkView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            checkView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            checkView.widthAnchor.constraint(equalToConstant: 16),
            checkView.heightAnchor.constraint(equalToConstant: 14),

            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 56)
        ])
    }

    func configure(row: SettingRow, isChecked: Bool = false) {
        titleLabel.text = row.title
        subtitleLabel.text = row.subtitle
        subtitleLabel.isHidden = (row.subtitle == nil)
        detailLabel.text = row.detail
        detailLabel.isHidden = (row.detail == nil)

        crownView.isHidden = row.icon != nil
        symbolView.isHidden = row.icon == nil
        if let icon = row.icon {
            symbolView.image = UIImage(systemName: icon)
        } else {
            crownView.image = UIImage(named: "crown-emblem-white")
        }

        chevron.isHidden = true
        pickerHint.isHidden = true
        toggleSwitch.isHidden = true
        checkView.isHidden = !isChecked

        switch row.kind {
        case .toggle:
            toggleSwitch.isHidden = false
            toggleSwitch.isOn = row.isOn
        case .picker:
            pickerHint.isHidden = false
        case .navigation:
            chevron.isHidden = isChecked
        case .value, .action:
            break
        }
    }

    @objc private func switchChanged() {
        onToggle?(toggleSwitch.isOn)
    }
}
