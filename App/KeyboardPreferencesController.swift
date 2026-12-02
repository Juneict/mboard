import UIKit

final class KeyboardPreferencesController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let file = KeyboardPreferences.sharedFile
    private lazy var preferences = KeyboardPreferences.load(from: file)

    private struct Choice {
        let id: String
        let title: String
        let example: String?
    }

    private let capitalizationStyles: [CapitalizationStyle?] = [nil] + CapitalizationStyle.allCases.map(Optional.some)
    private let alternativeStates: [Bool?] = [nil, true, false]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Keyboard Preferences"
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .clear
        tableView.accessibilityIdentifier = "keyboardPreferences"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)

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

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? capitalizationStyles.count : alternativeStates.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Auto-Capitalization" : "Key Alternatives"
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == 0
            ? "All enabled modes capitalize sentence starts. Changes apply when MBoard next opens."
            : "Shows the default hold result on keys in both languages, such as ဥ on က and é on e."
    }

    private func choice(at indexPath: IndexPath) -> (Choice, selected: Bool) {
        if indexPath.section == 1 {
            let state = alternativeStates[indexPath.row]
            let choice: Choice
            switch state {
            case true?: choice = Choice(id: "keyAlternatives.on", title: "On", example: nil)
            case false?: choice = Choice(id: "keyAlternatives.off", title: "Off", example: nil)
            case nil: choice = Choice(id: "keyAlternatives.existing", title: "Use Existing Setting", example: "Off on a new install.")
            }
            return (choice, state == preferences.keyAlternatives)
        }

        let style = capitalizationStyles[indexPath.row]
        let title: String
        let example: String
        switch style {
        case nil: (title, example) = ("Use Existing Setting", "Every English word in mixed text on a new install.")
        case .off?: (title, example) = ("Off", "hello. see you soon.")
        case .sentenceStarts?: (title, example) = ("Sentence starts only", "ဒီနေ့ team meeting")
        case .firstEnglishWord?: (title, example) = ("First English word after Burmese", "ဒီနေ့ Team meeting")
        case .everyEnglishWord?: (title, example) = ("Every English word in mixed text", "ဒီနေ့ Team Meeting")
        }
        return (Choice(id: "capitalization." + (style?.rawValue ?? "existing"), title: title, example: example),
                style == preferences.capitalization)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let (choice, selected) = choice(at: indexPath)
        let cell = UITableViewCell()
        var content = choice.example == nil ? UIListContentConfiguration.cell() : .subtitleCell()
        content.text = choice.title
        content.secondaryText = choice.example
        content.textProperties.numberOfLines = 0
        content.secondaryTextProperties.numberOfLines = 0
        cell.contentConfiguration = content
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
        guard !choice(at: indexPath).selected else { return }
        var updated = preferences
        if indexPath.section == 0 {
            updated.capitalization = capitalizationStyles[indexPath.row]
        } else {
            updated.keyAlternatives = alternativeStates[indexPath.row]
        }
        do {
            try updated.save(to: file)
            preferences = updated
            tableView.reloadData()
        } catch {
            let alert = UIAlertController(title: "Couldn’t Save Preference", message: "Please try again.", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }
}
