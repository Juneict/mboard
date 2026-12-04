import UIKit

final class KeyboardPreferencesController: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let file = KeyboardPreferences.sharedFile
    private var preferences = KeyboardPreferences()
    private var activeChoices = KeyboardPreferences.Choices()

    private enum Section: Int, CaseIterable {
        case capitalization, keyAlternatives, alternateGesture, numberRow, keyboardHeight, haptics, longPressDelay, aaCorrection, ai

        var title: String {
            switch self {
            case .ai: return "AI စာရေးအကူ"
            case .aaCorrection: return "ရေးချ (ာ) နှင့် မောက်ချ (ါ) ကို အလိုအလျောက်"
            case .capitalization: return "အင်္ဂလိပ်စာများစာလုံးကြီးနှင့်စခြင်း"
            case .keyAlternatives: return "အစားထိုးအက္ခရာများ"
            case .alternateGesture: return "Double-tap နဲ့ အစားထိုးအက္ခရာရွေး"
            case .numberRow: return "၁၂၃ ဂဏန်းတန်း"
            case .keyboardHeight: return "ကီးဘုတ်အမြင့်"
            case .haptics: return "ခလုတ်နှိပ်ချိန်တုန်ခါမှု (Haptic Feedback)"
            case .longPressDelay: return "ဖိထားရန်လိုအပ်ချိန် (Long-press Delay)"
            }
        }
    }

    private struct Choice {
        let id: String
        let title: String
        let example: String?
    }

    private let sections = Section.allCases.filter { $0 != .haptics || KeyboardHaptics.isSupported }
    private let capitalizationStyles = CapitalizationStyle.allCases
    private let enabledStates = [true, false]

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Keyboard Preferences"
        view.backgroundColor = .systemGroupedBackground
        tableView.backgroundColor = .clear
        tableView.accessibilityIdentifier = "keyboardPreferences"
        tableView.dataSource = self
        tableView.delegate = self
        tableView.sectionHeaderHeight = UITableView.automaticDimension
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

    func numberOfSections(in tableView: UITableView) -> Int { sections.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch sections[section] {
        case .capitalization: return capitalizationStyles.count
        case .keyAlternatives, .alternateGesture, .numberRow, .aaCorrection: return enabledStates.count
        case .haptics: return HapticMode.allCases.count + 1
        case .longPressDelay: return LongPressDelay.allCases.count
        case .ai: return WritingProvider.allCases.count
        case .keyboardHeight: return KeyboardHeight.allCases.count
        }
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        let header = UITableViewHeaderFooterView(reuseIdentifier: nil)
        let title = sections[section].title
        let label = makeGuideTextView(title, style: .footnote, color: .secondaryLabel,
                                      spacing: .primary, traits: traitCollection)
        label.isAccessibilityElement = true
        label.accessibilityLabel = title
        label.accessibilityIdentifier = "keyboardPreferences.header.\(sections[section].rawValue)"
        label.accessibilityTraits.insert(.header)
        header.contentView.addSubview(label)
        let margins = header.contentView.layoutMarginsGuide
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: margins.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: margins.trailingAnchor),
            label.topAnchor.constraint(equalTo: header.contentView.topAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: header.contentView.bottomAnchor, constant: -8)
        ])
        return header
    }

    private func choice(at indexPath: IndexPath) -> (Choice, selected: Bool) {
        let section = sections[indexPath.section]
        switch section {
        case .ai:
            let provider = WritingProvider.allCases[indexPath.row]
            let saved = KeyboardPreferences.apiKey(for: provider) != nil
            let active = saved && provider == preferences.selectedAIProvider
            let detail = active ? "အသုံးပြုနေသည်" : (saved ? "သိမ်းထားပြီး" : "ထည့်သွင်းရန်")
            return (Choice(id: "ai." + provider.rawValue, title: provider.name + " API key", example: detail), active)
        case .aaCorrection:
            let enabled = enabledStates[indexPath.row]
            return (Choice(id: enabled ? "aaCorrection.on" : "aaCorrection.off",
                           title: enabled ? "ပြင်ပါ" : "မပြင်ပါနှင့်", example: nil),
                    enabled == activeChoices.correctsAA)
        case .alternateGesture:
            let enabled = enabledStates[indexPath.row]
            return (Choice(id: enabled ? "doubleTapAlternates.on" : "doubleTapAlternates.off",
                           title: enabled ? "အသုံးပြုမည်" : "အသုံးမပြုပါ", example: nil),
                    enabled == (activeChoices.alternateGesture == .doubleTap))
        case .keyAlternatives:
            let enabled = enabledStates[indexPath.row]
            return (Choice(id: enabled ? "keyAlternatives.on" : "keyAlternatives.off",
                           title: enabled ? "ပင်မကီးဘုတ်တွင်ပြပါ" : "ပင်မကီးဘုတ်တွင်မပြပါနှင့်", example: nil),
                    enabled == activeChoices.keyAlternatives)
        case .numberRow:
            let enabled = enabledStates[indexPath.row]
            return (Choice(id: enabled ? "numberRow.on" : "numberRow.off",
                           title: enabled ? "ပင်မကီးဘုတ်တွင်ပြပါ" : "ပင်မကီးဘုတ်တွင်မပြပါနှင့်", example: nil),
                    enabled == activeChoices.numberRow)
        case .keyboardHeight:
            let height = KeyboardHeight.allCases[indexPath.row]
            return (Choice(id: "keyboardHeight." + height.rawValue,
                           title: height == .default ? "ပုံမှန်အတိုင်းထားမည်" : "ပိုမြှင့်ထားမည်", example: nil),
                    height == activeChoices.keyboardHeight)
        case .haptics:
            if isAccessShortcut(indexPath) {
                return (Choice(id: "haptics.openFullAccess", title: "Full Access Setting ဖွင့်ရန်", example: nil), false)
            }
            let mode = HapticMode.allCases[indexPath.row]
            let title: String
            switch mode {
            case .everyKeypress: title = "နှိပ်လိုက်တိုင်း"
            case .alternatesOnly: title = "ဖိ၍ရွေးချိန်တွင်သာ"
            case .off: title = "ပိတ်ထားပါ"
            }
            return (Choice(id: "haptics." + mode.rawValue, title: title, example: nil), mode == activeChoices.haptics)
        case .longPressDelay:
            let delay = LongPressDelay.allCases[indexPath.row]
            let title: String
            switch delay {
            case .short: title = "တို"
            case .normal: title = "ပုံမှန်"
            case .long: title = "ရှည်"
            }
            return (Choice(id: "longPressDelay." + delay.rawValue, title: title, example: nil),
                    delay == activeChoices.longPressDelay)
        case .capitalization:
            return capitalizationChoice(at: indexPath.row)
        }
    }

    private func capitalizationChoice(at row: Int) -> (Choice, selected: Bool) {
        let style = capitalizationStyles[row]
        let title: String
        let example: String
        switch style {
        case .off: (title, example) = ("ပိတ်ထားပါ", "hello. see you soon.")
        case .sentenceStarts: (title, example) = ("အင်္ဂလိပ်စာကြောင်းသီးသန့်မှသာ စမည်", "The team meets today.")
        case .firstEnglishWord: (title, example) = ("မြန်မာစာနောက် ပထမဆုံးအင်္ဂလိပ်စာလုံး", "ဒီနေ့ Team meeting")
        case .everyEnglishWord: (title, example) = ("မြန်မာနောက် အင်္ဂလိပ်စာလုံးတိုင်း", "ဒီနေ့ Team Meeting")
        }
        return (Choice(id: "capitalization." + style.rawValue, title: title, example: example),
                style == activeChoices.capitalization)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let (choice, selected) = choice(at: indexPath)
        let cell = UITableViewCell()
        let shortcut = isAccessShortcut(indexPath) || sections[indexPath.section] == .ai
        let title = makeGuideTextView(choice.title, style: .body, color: shortcut ? view.tintColor : .label,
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
        cell.accessoryType = shortcut ? .disclosureIndicator : (selected ? .checkmark : .none)
        cell.isAccessibilityElement = true
        cell.accessibilityIdentifier = choice.id
        cell.accessibilityLabel = choice.title
        cell.accessibilityValue = choice.example
        cell.accessibilityTraits = selected ? [.button, .selected] : .button
        return cell
    }

    private func isAccessShortcut(_ indexPath: IndexPath) -> Bool {
        sections[indexPath.section] == .haptics && indexPath.row == HapticMode.allCases.count
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        var updated = preferences
        switch sections[indexPath.section] {
        case .ai:
            editAPIKey(for: WritingProvider.allCases[indexPath.row])
            return
        case .aaCorrection: updated.correctsAA = enabledStates[indexPath.row]
        case .capitalization: updated.capitalization = capitalizationStyles[indexPath.row]
        case .alternateGesture: updated.alternateGesture = enabledStates[indexPath.row] ? .doubleTap : .longPress
        case .keyAlternatives: updated.keyAlternatives = enabledStates[indexPath.row]
        case .numberRow: updated.numberRow = enabledStates[indexPath.row]
        case .haptics:
            if isAccessShortcut(indexPath) {
                openMBoardSystemSettings()
                return
            }
            updated.haptics = HapticMode.allCases[indexPath.row]
        case .longPressDelay: updated.longPressDelay = LongPressDelay.allCases[indexPath.row]
        case .keyboardHeight: updated.keyboardHeight = KeyboardHeight.allCases[indexPath.row]
        }
        guard updated != preferences else { return }
        do {
            try updated.save(to: file)
            reloadChoices()
        } catch {
            let alert = UIAlertController(title: "Setting ကို သိမ်းလို့မရပါ", message: "ထပ်စမ်းကြည့်ပါ။", preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "OK", style: .default))
            present(alert, animated: true)
        }
    }

    private func editAPIKey(for provider: WritingProvider) {
        let alert = UIAlertController(title: provider.name + " API key",
                                     message: "ကိုယ်ပိုင် API key ကို ထည့်ပါ။ Preview တောင်းသည့်အခါ ရွေးထားသောစာကို \(provider.recipient) သို့ ပို့ပါမည်။",
                                     preferredStyle: .alert)
        alert.addTextField { field in
            field.isSecureTextEntry = true
            field.placeholder = provider.name + " API key"
            field.autocapitalizationType = .none
            field.autocorrectionType = .no
        }
        func apply(_ newKey: String?) {
            do {
                if let newKey, !KeyboardPreferences.saveAPIKey(newKey, for: provider) {
                    throw CocoaError(.fileWriteUnknown)
                }
                if newKey != "" {
                    var updated = KeyboardPreferences.load(from: file)
                    updated.aiProvider = provider
                    try updated.save(to: file)
                }
                reloadChoices()
            } catch {
                let error = UIAlertController(title: "Key ကို သိမ်းလို့မရပါ", message: nil, preferredStyle: .alert)
                error.addAction(UIAlertAction(title: "OK", style: .default))
                present(error, animated: true)
            }
        }
        alert.addAction(UIAlertAction(title: "သိမ်းမယ်", style: .default) { [weak alert] _ in
            guard let key = alert?.textFields?.first?.text?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !key.isEmpty else { return }
            apply(key)
        })
        if KeyboardPreferences.apiKey(for: provider) != nil {
            if provider != preferences.selectedAIProvider {
                alert.addAction(UIAlertAction(title: "ဒီ key ကို သုံးမယ်", style: .default) { _ in apply(nil) })
            }
            alert.addAction(UIAlertAction(title: "Key ဖယ်ရှားမယ်", style: .destructive) { _ in apply("") })
        }
        alert.addAction(UIAlertAction(title: "မလုပ်တော့ပါ", style: .cancel))
        present(alert, animated: true)
    }

    @objc private func reloadChoices() {
        preferences = KeyboardPreferences.load(from: file)
        activeChoices = preferences.activeChoices(from: file)
        tableView.reloadData()
    }

    @objc private func contentSizeDidChange() {
        tableView.reloadData()
    }
}
