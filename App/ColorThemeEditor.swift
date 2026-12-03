import UIKit

final class ColorThemeEditor: UITableViewController, UITextFieldDelegate, UIColorPickerViewControllerDelegate {
    private enum Section: Int, CaseIterable { case preview, name, background, keycaps, style, delete }
    private var draft: CustomColorTheme
    private let isEditingTheme: Bool
    private let nameField = UITextField()
    private let swatch = UIView(frame: CGRect(x: 0, y: 0, width: 32, height: 26))
    private let capSwitch = UISwitch()
    private let styles = UISegmentedControl(items: ["Auto", "Light", "Dark"])

    init(theme: CustomColorTheme?) {
        draft = theme ?? CustomColorTheme()
        isEditingTheme = theme != nil
        super.init(style: .insetGrouped)
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = isEditingTheme ? "Edit Color Theme" : "New Color Theme"
        tableView.cellLayoutMarginsFollowReadableWidth = true
        tableView.keyboardDismissMode = .onDrag
        navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .save, target: self, action: #selector(save))
        nameField.placeholder = "Theme name (optional)"
        nameField.text = draft.name
        nameField.accessibilityLabel = "Theme name"
        nameField.returnKeyType = .done
        nameField.delegate = self
        nameField.font = .preferredFont(forTextStyle: .body)
        nameField.adjustsFontForContentSizeCategory = true
        swatch.layer.cornerRadius = 6
        swatch.layer.cornerCurve = .continuous
        swatch.layer.borderWidth = 1
        swatch.layer.borderColor = UIColor.systemGray3.cgColor
        swatch.isUserInteractionEnabled = false
        swatch.backgroundColor = draft.palette.canvas
        capSwitch.isOn = draft.showsKeycaps
        capSwitch.accessibilityLabel = "Show keycaps"
        capSwitch.addTarget(self, action: #selector(keycapsChanged), for: .valueChanged)
        styles.selectedSegmentIndex = CustomColorTheme.KeyStyle.allCases.firstIndex(of: draft.keyStyle) ?? 0
        styles.addTarget(self, action: #selector(styleChanged), for: .valueChanged)
        NotificationCenter.default.addObserver(self, selector: #selector(refreshPreview),
                                               name: UIAccessibility.buttonShapesEnabledStatusDidChangeNotification, object: nil)
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool { textField.resignFirstResponder() }

    override func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section) {
        case .style: return draft.showsKeycaps ? 1 : 0
        case .delete: return isEditingTheme ? 1 : 0
        default: return 1
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        Section(rawValue: section) == .style && draft.showsKeycaps ? "Key style" : nil
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        cell.selectionStyle = .none
        var content = cell.defaultContentConfiguration()
        switch Section(rawValue: indexPath.section)! {
        case .preview: return ThemePreviewCell(theme: .custom(draft))
        case .name, .style:
            let control: UIView = indexPath.section == Section.name.rawValue ? nameField : styles
            control.translatesAutoresizingMaskIntoConstraints = false
            cell.contentView.addSubview(control)
            let margins = cell.contentView.layoutMarginsGuide
            NSLayoutConstraint.activate([
                control.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
                control.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
                control.topAnchor.constraint(equalTo: margins.topAnchor),
                control.bottomAnchor.constraint(equalTo: margins.bottomAnchor),
                control.heightAnchor.constraint(greaterThanOrEqualToConstant: 32)
            ])
            return cell
        case .background:
            content.text = "Background color"
            cell.accessoryView = swatch
            cell.accessibilityIdentifier = "themeBackground"
            cell.accessibilityTraits.insert(.button)
            cell.accessibilityValue = String(format: "#%06X", draft.rgb)
        case .keycaps:
            content.text = "Show keycaps"
            cell.accessoryView = capSwitch
        case .delete:
            content.text = "Delete Theme"
            content.textProperties.color = .systemRed
            cell.selectionStyle = .default
            cell.accessibilityTraits.insert(.button)
        }
        cell.contentConfiguration = content
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch Section(rawValue: indexPath.section) {
        case .background:
            view.endEditing(true)
            let picker = UIColorPickerViewController()
            picker.modalPresentationStyle = .pageSheet
            picker.sheetPresentationController?.detents = [.medium(), .large()]
            picker.sheetPresentationController?.prefersGrabberVisible = true
            picker.delegate = self
            picker.supportsAlpha = false
            picker.selectedColor = draft.palette.canvas
            present(picker, animated: true)
        case .name: nameField.becomeFirstResponder()
        case .delete:
            let alert = UIAlertController(title: "Delete this theme?", message: draft.title, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in self?.removeTheme() })
            present(alert, animated: true)
        default: break
        }
    }

    func colorPickerViewController(_ viewController: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let cg = color.cgColor.converted(to: space, intent: .relativeColorimetric, options: nil),
              let values = cg.components, values.count >= 3 else { return }
        func byte(_ value: CGFloat) -> UInt32 { UInt32((max(0, min(1, value)) * 255).rounded()) }
        draft.rgb = byte(values[0]) << 16 | byte(values[1]) << 8 | byte(values[2])
        swatch.backgroundColor = draft.palette.canvas
        let row = IndexPath(row: 0, section: Section.background.rawValue)
        tableView.cellForRow(at: row)?.accessibilityValue = String(format: "#%06X", draft.rgb)
        refreshPreview()
    }

    @objc private func keycapsChanged() {
        draft.showsKeycaps = capSwitch.isOn
        refreshPreview()
        tableView.reloadSections(IndexSet(integer: Section.style.rawValue), with: .none)
    }

    @objc private func styleChanged() {
        draft.keyStyle = CustomColorTheme.KeyStyle.allCases[styles.selectedSegmentIndex]
        refreshPreview()
    }

    @objc private func refreshPreview() {
        let row = IndexPath(row: 0, section: Section.preview.rawValue)
        (tableView.cellForRow(at: row) as? ThemePreviewCell)?.display(.custom(draft))
    }

    @objc private func save() {
        draft.name = nameField.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        do {
            try draft.write()
            guard KeyboardTheme.custom(draft).save() else { throw CocoaError(.fileWriteUnknown) }
            navigationController?.popViewController(animated: true)
        } catch { showFailure("Couldn’t save theme") }
    }

    private func removeTheme() {
        do {
            try draft.write(deleting: true)
            navigationController?.popViewController(animated: true)
        } catch { showFailure("Couldn’t delete theme") }
    }

    private func showFailure(_ title: String) {
        let alert = UIAlertController(title: title, message: nil, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
