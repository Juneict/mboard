import UIKit

final class KeyboardPreferencesController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let file = KeyboardPreferences.sharedFile
    private var preferences = KeyboardPreferences()
    private var activeChoices = (capitalization: KeyboardPreferences.defaultCapitalization,
                                 keyAlternatives: KeyboardPreferences.defaultKeyAlternatives)

    private struct Choice {
        let id: String
        let title: String
        let example: String?
    }

    private let capitalizationStyles = CapitalizationStyle.allCases
    private let alternativeStates = [true, false]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Keyboard Preferences"
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .clear
        tableView.accessibilityIdentifier = "keyboardPreferences"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.sectionHeaderHeight = UITableView.automaticDimension
        tableView.sectionFooterHeight = UITableView.automaticDimension
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NotificationCenter.default.addObserver(self, selector: #selector(contentSizeDidChange),
                                               name: UIContentSizeCategory.didChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(reloadChoices),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)

        let safeArea = view.safeAreaLayoutGuide
        let fullWidth = tableView.widthAnchor.constraint(equalTo: safeArea.widthAnchor)
        fullWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            tableView.centerXAnchor.constraint(equalTo: safeArea.centerXAnchor),
            tableView.widthAnchor.constraint(lessThanOrEqualTo: safeArea.widthAnchor),
            tableView.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            fullWidth,
            tableView.topAnchor.constraint(equalTo: safeArea.topAnchor),
            tableView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadChoices()
    }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? capitalizationStyles.count : alternativeStates.count
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let title = section == 0 ? "အင်္ဂလိပ်စာများ စာလုံးကြီးနှင့်စခြင်း" : "အစားထိုးအက္ခရာ"
        return sectionText(title, identifier: "keyboardPreferences.header.\(section)", isHeader: true)
    }

    func tableView(_ tableView: UITableView, viewForFooterInSection section: Int) -> UIView? {
        let text = section == 0
            ? "ပိတ်မထားလျှင် အင်္ဂလိပ်စာကြောင်းတိုင်းကို အလိုအလျှောက် အကြီးနှင့်စပါသည်။"
            : "အစားထိုးအက္ခရာဆိုသည်မှာ Key ကို ခဏဖိထားလျှင်ရမည့် အက္ခရာကို ဆိုလိုသည်"
        return sectionText(text, identifier: "keyboardPreferences.footer.\(section)", isHeader: false)
    }

    private func choice(at indexPath: IndexPath) -> (Choice, selected: Bool) {
        if indexPath.section == 1 {
            let state = alternativeStates[indexPath.row]
            let choice = state ? Choice(id: "keyAlternatives.on", title: "ပြပါ", example: nil)
                : Choice(id: "keyAlternatives.off", title: "မပြပါနှင့်", example: nil)
            return (choice, state == activeChoices.keyAlternatives)
        }

        let style = capitalizationStyles[indexPath.row]
        let title: String
        let example: String
        switch style {
        case .off: (title, example) = ("ပိတ်", "hello. see you soon.")
        case .sentenceStarts: (title, example) = ("အင်္ဂလိပ်စာကြောင်းသီးသန့်မှသာစမည်", "ဒီနေ့ team meeting")
        case .firstEnglishWord: (title, example) = ("မြန်မာစာနောက် ပထမဆုံး အင်္ဂလိပ်စာလုံး", "ဒီနေ့ Team meeting")
        case .everyEnglishWord: (title, example) = ("မြန်မာနောက်အင်္ဂလိပ်စာလုံးတိုင်း", "ဒီနေ့ Team Meeting")
        }
        return (Choice(id: "capitalization." + style.rawValue, title: title, example: example),
                style == activeChoices.capitalization)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let (choice, selected) = choice(at: indexPath)
        let cell = UITableViewCell()
        let title = makeGuideTextView(choice.title, style: .body, color: .label,
                                     spacing: .primary, traits: traitCollection)
        let stack = UIStackView(arrangedSubviews: [title])
        if let example = choice.example {
            stack.addArrangedSubview(makeGuideTextView(example, style: .subheadline, color: .secondaryLabel,
                                                      spacing: .secondary, traits: traitCollection))
        }
        stack.axis = .vertical
        stack.spacing = 4
        stack.isUserInteractionEnabled = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        cell.contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: cell.contentView.layoutMarginsGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: cell.contentView.topAnchor, constant: 10),
            stack.bottomAnchor.constraint(equalTo: cell.contentView.bottomAnchor, constant: -10)
        ])
        cell.accessoryType = selected ? .checkmark : .none
        cell.isAccessibilityElement = true
        cell.accessibilityIdentifier = choice.id
        cell.accessibilityLabel = choice.title
        cell.accessibilityValue = choice.example
        cell.accessibilityTraits = selected ? [.button, .selected] : .button
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        var updated = preferences
        if indexPath.section == 0 {
            let style = capitalizationStyles[indexPath.row]
            guard preferences.capitalization != style else { return }
            updated.capitalization = style
        } else {
            let enabled = alternativeStates[indexPath.row]
            guard preferences.keyAlternatives != enabled else { return }
            updated.keyAlternatives = enabled
        }
        do {
            try updated.save(to: file)
            reloadChoices()
        } catch {
            let alert = UIAlertController(title: "Setting ကို သိမ်းလို့မရပါ", message: "ထပ်စမ်းကြည့်ပါ။", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

    @objc private func reloadChoices() {
        preferences = KeyboardPreferences.load(from: file)
        activeChoices = preferences.activeChoices(from: file)
        tableView.reloadData()
    }

    @objc private func contentSizeDidChange() {
        tableView.reloadData()
    }

    private func sectionText(_ text: String, identifier: String, isHeader: Bool) -> UITableViewHeaderFooterView {
        let section = UITableViewHeaderFooterView(reuseIdentifier: nil)
        let label = makeGuideTextView(text, style: .footnote, color: .secondaryLabel,
                                     spacing: isHeader ? .primary : .secondary, traits: traitCollection)
        label.isAccessibilityElement = true
        label.accessibilityLabel = text
        label.accessibilityIdentifier = identifier
        if isHeader { label.accessibilityTraits.insert(.header) }
        section.contentView.addSubview(label)
        let margins = section.contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            label.topAnchor.constraint(equalTo: section.contentView.topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: section.contentView.bottomAnchor, constant: -8)
        ])
        return section
    }
}
