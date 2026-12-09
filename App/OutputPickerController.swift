import UIKit

/// 投屏输出选择页：对齐参考包 app-output.png。
/// 四个通道（皇冠 无线亿联 / CarLife / 浏览器 / AirPlay），左侧蓝底图标，右侧当前项打勾。
final class OutputPickerController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let choices = OutputChoice.allCases
    private var selected: OutputChoice = .crownRelay
    private var tableView: UITableView!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.background
        title = "投屏输出"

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

    func numberOfSections(in tableView: UITableView) -> Int { 1 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { choices.count }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat { 62 }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "IconRowCell", for: indexPath) as! IconRowCell
        let choice = choices[indexPath.row]
        let row = SettingRow(title: choice.title, icon: choice.icon, detail: nil,
                             subtitle: choice.subtitle, kind: .navigation)
        cell.configure(row: row, isChecked: choice == selected)
        cell.selectionStyle = .default
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        selected = choices[indexPath.row]
        tableView.reloadData()
    }
}
