import UIKit

final class ThemesController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let table = UITableView(frame: .zero, style: .insetGrouped)
    private var selected = KeyboardTheme.current

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Themes"
        view.backgroundColor = .systemGroupedBackground
        table.backgroundColor = .clear
        table.dataSource = self
        table.delegate = self
        table.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(table)
        let safe = view.safeAreaLayoutGuide
        let width = table.widthAnchor.constraint(equalTo: safe.widthAnchor)
        width.priority = .defaultHigh
        NSLayoutConstraint.activate([
            width, table.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            table.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            table.topAnchor.constraint(equalTo: safe.topAnchor),
            table.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        NotificationCenter.default.addObserver(self, selector: #selector(refresh),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc private func refresh() {
        selected = .current
        table.reloadData()
    }

    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        super.traitCollectionDidChange(previousTraitCollection)
        if isViewLoaded && traitCollection.hasDifferentColorAppearance(comparedTo: previousTraitCollection) {
            table.reloadData()
        }
    }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? 1 : KeyboardTheme.allCases.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        if indexPath.section == 0 {
            cell.selectionStyle = .none
            let preview = previewView()
            preview.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(preview)
            NSLayoutConstraint.activate([
                preview.leadingAnchor.constraint(equalTo: cell.contentView.leadingAnchor),
                preview.trailingAnchor.constraint(equalTo: cell.contentView.trailingAnchor),
                preview.topAnchor.constraint(equalTo: cell.contentView.topAnchor),
                preview.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor)
            ])
            cell.isAccessibilityElement = true
            cell.accessibilityLabel = selected.title + " keyboard preview"
            return cell
        }
        let theme = KeyboardTheme.allCases[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = theme.title
        content.image = theme.swatch(in: traitCollection)
        cell.contentConfiguration = content
        cell.accessibilityIdentifier = "theme." + theme.rawValue
        cell.accessibilityTraits.insert(.button)
        if theme == selected {
            cell.accessoryType = .checkmark
            cell.accessibilityTraits.insert(.selected)
        }
        return cell
    }

    func tableView(_ tableView: UITableView, willSelectRowAt indexPath: IndexPath) -> IndexPath? {
        indexPath.section == 1 ? indexPath : nil
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        table.deselectRow(at: indexPath, animated: true)
        let theme = KeyboardTheme.allCases[indexPath.row]
        guard theme != selected else { return }
        guard theme.save() else {
            let alert = UIAlertController(title: "Couldn’t save theme", message: nil, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
            return
        }
        selected = theme
        table.reloadData()
    }

    // A sample of the real Burmese rows, with the toolbar on its own neutral surface.
    private func previewView() -> UIView {
        let mark = UIImageView(image: UIImage(named: "MBoardMark"))
        mark.layer.cornerRadius = 5
        mark.layer.cornerCurve = .continuous
        mark.clipsToBounds = true
        let hide = UIImageView(image: UIImage(systemName: "keyboard.chevron.compact.down"))
        for icon in [mark, hide] {
            icon.contentMode = .scaleAspectFit
            icon.widthAnchor.constraint(equalToConstant: 24).isActive = true
        }
        hide.tintColor = .secondaryLabel
        let toolbar = UIStackView(arrangedSubviews: [mark, UIView(), hide])
        toolbar.backgroundColor = .secondarySystemGroupedBackground
        toolbar.isLayoutMarginsRelativeArrangement = true
        toolbar.directionalLayoutMargins = .init(top: 8, leading: 14, bottom: 8, trailing: 14)
        let palette = selected.palette
        let keys = UIStackView()
        keys.axis = .vertical
        keys.spacing = 5
        keys.isLayoutMarginsRelativeArrangement = true
        let inset = selected.extraVerticalInset
        keys.directionalLayoutMargins = .init(top: 5 + inset, leading: 5, bottom: 6 + inset, trailing: 5)
        keys.overrideUserInterfaceStyle = selected.style
        keys.backgroundColor = selected == .system ? .systemGray4 : palette.canvas

        func key(_ text: String, _ color: UIColor) -> UILabel {
            let label = UILabel()
            label.text = text
            label.textAlignment = .center
            label.font = .systemFont(ofSize: 19)
            label.adjustsFontSizeToFitWidth = true
            label.backgroundColor = color
            label.layer.cornerRadius = 6
            label.clipsToBounds = true
            return label
        }
        let letters = UIStackView(arrangedSubviews: ["ဆ", "တ", "န", "မ", "အ", "ပ", "က", "င", "သ", "စ"].map {
            key($0, palette.letter)
        })
        letters.spacing = 4
        letters.distribution = .fillEqually
        let space = key("မြန်မာ", palette.letter)
        let lower = UIStackView(arrangedSubviews: [key("?၁၂၃", palette.modifier), key("abc", palette.accent),
                                                space, key("↵", palette.modifier)])
        lower.spacing = 4
        for cap in lower.arrangedSubviews where cap !== space {
            cap.widthAnchor.constraint(equalTo: lower.widthAnchor, multiplier: 0.16).isActive = true
        }
        keys.addArrangedSubview(letters)
        keys.addArrangedSubview(lower)
        for row in [letters, lower] { row.heightAnchor.constraint(equalToConstant: 38).isActive = true }
        let stack = UIStackView(arrangedSubviews: [toolbar, keys])
        stack.axis = .vertical
        toolbar.heightAnchor.constraint(equalToConstant: 39).isActive = true
        stack.accessibilityElementsHidden = true
        return stack
    }
}
