import UIKit

final class ColorThemeEditor: UITableViewController, UITextFieldDelegate {
    private enum Section: Int, CaseIterable { case preview, name, background, keycaps, style, delete }
    private var draft: CustomColorTheme
    private let isEditingTheme: Bool
    private let nameField = UITextField()
    private let backgrounds = UISegmentedControl(items: ["Color", "Clear"])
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
        backgrounds.accessibilityLabel = "Background"
        backgrounds.selectedSegmentIndex = draft.clearBackground ? 1 : 0
        backgrounds.addTarget(self, action: #selector(backgroundChanged), for: .valueChanged)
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
        case .background: return draft.clearBackground ? 1 : 2
        case .style: return draft.showsKeycaps ? 1 : 0
        case .delete: return isEditingTheme ? 1 : 0
        default: return 1
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section) {
        case .background: return "Background"
        case .style where draft.showsKeycaps: return "Key style"
        default: return nil
        }
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell()
        cell.selectionStyle = .none
        var content = cell.defaultContentConfiguration()
        switch Section(rawValue: indexPath.section)! {
        case .preview: return ThemePreviewCell(theme: .custom(draft))
        case .background where indexPath.row == 1:
            content.text = "Choose color"
            swatch.backgroundColor = draft.palette.canvas
            cell.accessoryView = swatch
            cell.accessibilityIdentifier = "themeBackground"
            cell.accessibilityTraits.insert(.button)
            cell.accessibilityValue = String(format: "#%06X", draft.rgb)
        case .name, .style, .background:
            let control: UIView
            switch Section(rawValue: indexPath.section) {
            case .name: control = nameField
            case .background: control = backgrounds
            default: control = styles
            }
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
        case .background where indexPath.row == 1:
            view.endEditing(true)
            let chooser = ThemeColorChooser(theme: draft) { [weak self] rgb in
                guard let self else { return }
                draft.rgb = rgb
                swatch.backgroundColor = draft.palette.canvas
                tableView.cellForRow(at: indexPath)?.accessibilityValue = String(format: "#%06X", rgb)
                refreshPreview()
            }
            navigationController?.pushViewController(chooser, animated: true)
        case .name: nameField.becomeFirstResponder()
        case .delete:
            let alert = UIAlertController(title: "Delete this theme?", message: draft.title, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
            alert.addAction(UIAlertAction(title: "Delete", style: .destructive) { [weak self] _ in self?.removeTheme() })
            present(alert, animated: true)
        default: break
        }
    }

    @objc private func backgroundChanged() {
        draft.clearBackground = backgrounds.selectedSegmentIndex == 1
        let colorRow = IndexPath(row: 1, section: Section.background.rawValue)
        if draft.clearBackground { tableView.deleteRows(at: [colorRow], with: .fade) }
        else { tableView.insertRows(at: [colorRow], with: .fade) }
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

/// Put the native picker and the live sample on the same surface so the picker
/// cannot dim the sample or cover it when its controls expand.
private final class ThemeColorChooser: UIViewController, UIColorPickerViewControllerDelegate {
    private var theme: CustomColorTheme
    private let onChange: (UInt32) -> Void
    private let sample: ThemePreviewView
    private let picker = UIColorPickerViewController()
    private let stack = UIStackView()
    private var landscapeConstraints: [NSLayoutConstraint] = []

    init(theme: CustomColorTheme, onChange: @escaping (UInt32) -> Void) {
        self.theme = theme
        self.onChange = onChange
        sample = ThemePreviewView(theme: .custom(theme))
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Background Color"
        view.backgroundColor = .systemGroupedBackground
        sample.accessibilityIdentifier = "liveColorPreview"
        sample.layer.cornerRadius = 12
        sample.layer.cornerCurve = .continuous
        sample.clipsToBounds = true
        picker.supportsAlpha = false
        picker.selectedColor = theme.palette.canvas
        picker.delegate = self
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        stack.addArrangedSubview(sample)
        addChild(picker)
        stack.addArrangedSubview(picker.view)
        picker.didMove(toParent: self)
        let safe = view.safeAreaLayoutGuide
        let width = stack.widthAnchor.constraint(equalTo: safe.widthAnchor, constant: -32)
        width.priority = .defaultHigh
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: safe.centerXAnchor), width,
            stack.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            stack.topAnchor.constraint(equalTo: safe.topAnchor, constant: 8),
            stack.bottomAnchor.constraint(equalTo: safe.bottomAnchor)
        ])
        landscapeConstraints = [
            sample.widthAnchor.constraint(equalTo: stack.widthAnchor, multiplier: 0.40),
            picker.view.heightAnchor.constraint(equalTo: stack.heightAnchor)
        ]
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        let beside = view.bounds.height < 500 && view.bounds.width > view.bounds.height
        let axis: NSLayoutConstraint.Axis = beside ? .horizontal : .vertical
        guard stack.axis != axis else { return }
        NSLayoutConstraint.deactivate(landscapeConstraints)
        stack.axis = axis
        stack.alignment = beside ? .center : .fill
        if beside { NSLayoutConstraint.activate(landscapeConstraints) }
    }

    func colorPickerViewController(_ viewController: UIColorPickerViewController, didSelect color: UIColor, continuously: Bool) {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let cg = color.cgColor.converted(to: space, intent: .relativeColorimetric, options: nil),
              let values = cg.components, values.count >= 3 else { return }
        func byte(_ value: CGFloat) -> UInt32 { UInt32((max(0, min(1, value)) * 255).rounded()) }
        let rgb = byte(values[0]) << 16 | byte(values[1]) << 8 | byte(values[2])
        guard theme.rgb != rgb else { return }
        theme.rgb = rgb
        sample.display(.custom(theme))
        onChange(rgb)
    }
}
