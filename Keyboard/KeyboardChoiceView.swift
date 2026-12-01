import UIKit

final class KeyboardChoiceView: KeyboardPanelView {
    private weak var selectedButton: UIButton?

    convenience init(keyboardHeight: KeyboardHeight, onSelect: @escaping (KeyboardHeight) -> Void) {
        self.init(title: "Keyboard Height", identifier: "keyboardHeight", portraitHeight: 300,
                  explanation: "Applies to both languages. Extra height is limited in short windows and compact landscape.",
                  choices: KeyboardHeight.allCases, selected: keyboardHeight, describe: { style in
            switch style {
            case .default: return ("Default", "The current automatic keyboard size.")
            case .taller: return ("Taller", "More vertical room for typing keys. Letter sizes stay the same.")
            }
        }, onSelect: onSelect)
    }

    convenience init(longPressDelay: LongPressDelay, onSelect: @escaping (LongPressDelay) -> Void) {
        self.init(title: "Long-Press Delay", identifier: "longPressDelay", portraitHeight: 406,
                  explanation: "Hold for the default alternate. Keep holding for all choices. Also adjusts the emoji shortcut, Space cursor dragging, Delete repeat and emoji variations.",
                  choices: LongPressDelay.allCases, selected: longPressDelay, describe: { delay in
            switch delay {
            case .short: return ("Short", "Responds sooner. Default setting.")
            case .normal: return ("Normal", "The original hold delay.")
            case .long: return ("Long", "Allows more time before a hold responds.")
            }
        }, onSelect: onSelect)
    }

    convenience init(selected: CapitalizationStyle, onSelect: @escaping (CapitalizationStyle) -> Void) {
        self.init(title: "Auto-Capitalization", identifier: "capitalization", portraitHeight: 406,
                  explanation: "All enabled modes capitalize sentence starts.",
                  choices: CapitalizationStyle.allCases, selected: selected, describe: { style in
            switch style {
            case .off: return ("Off", "hello. see you soon.")
            case .sentenceStarts: return ("Sentence starts only", "ဒီနေ့ team meeting")
            case .firstEnglishWord: return ("First English word after Burmese", "ဒီနေ့ Team meeting")
            case .everyEnglishWord: return ("Every English word in mixed text", "ဒီနေ့ Team Meeting")
            }
        }, onSelect: onSelect)
    }

    convenience init(hapticMode: HapticMode, fullAccess: Bool, onPrivacy: @escaping () -> Void, onSelect: @escaping (HapticMode) -> Void) {
        let supported = KeyboardHaptics.isSupported
        let message: String
        let path: String?
        let height: CGFloat
        if !supported {
            message = "Keyboard haptics are unavailable on this device."
            path = nil
            height = 275
        } else if fullAccess {
            message = "Allow Full Access is on."
            path = nil
            height = 380
        } else {
            message = "To feel key taps, turn on Allow Full Access."
            path = "Settings → General → Keyboard → Keyboards → MBoard"
            height = 396
        }
        self.init(title: "Haptic Feedback", identifier: "haptics", portraitHeight: height,
                  explanation: message, settingsPath: path,
                  choices: supported ? HapticMode.allCases : [], selected: hapticMode, describe: { mode in
            switch mode {
            case .everyKeypress: return ("Every Keypress", "One light tap when MBoard accepts a key.")
            case .alternatesOnly: return ("Alternates Only", "One light tap when a held character’s alternate is ready.")
            case .off: return ("Off", "Type without haptic feedback.")
            }
        }, onSelect: onSelect)
        let privacy = UIButton(type: .system)
        privacy.setTitle("Privacy Policy", for: .normal)
        privacy.titleLabel?.font = .preferredFont(forTextStyle: .footnote)
        privacy.titleLabel?.adjustsFontForContentSizeCategory = true
        privacy.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        privacy.addAction(UIAction { _ in onPrivacy() }, for: .primaryActionTriggered)
        content.addArrangedSubview(privacy)
    }

    private init<Choice: RawRepresentable & Equatable>(title: String, identifier: String, portraitHeight: CGFloat,
                 explanation text: String, settingsPath: String? = nil,
                 choices values: [Choice], selected: Choice, describe: (Choice) -> (String, String),
                 onSelect: @escaping (Choice) -> Void) where Choice.RawValue == String {
        super.init(title: title, preferredPortraitHeight: portraitHeight)
        accessibilityIdentifier = identifier + "Panel"
        let explanation = label(text, size: 14)
        explanation.textAlignment = .center
        explanation.textColor = .secondaryLabel
        content.addArrangedSubview(explanation)
        if let settingsPath {
            let path = label(settingsPath, size: 13)
            path.textAlignment = .center
            path.textColor = .secondaryLabel
            content.setCustomSpacing(8, after: explanation)
            content.addArrangedSubview(path)
        }

        guard !values.isEmpty else { return }
        let choices = UIStackView()
        choices.axis = .vertical
        choices.backgroundColor = .secondarySystemGroupedBackground
        choices.layer.cornerRadius = 14
        choices.layer.cornerCurve = .continuous
        choices.clipsToBounds = true
        content.addArrangedSubview(choices)

        for (index, choice) in values.enumerated() {
            let (title, example) = describe(choice)
            let button = UIButton(type: .custom)
            button.isSelected = choice == selected
            if button.isSelected { selectedButton = button }
            button.addAction(UIAction { [weak self, weak button] _ in
                guard let self, let button, !button.isSelected else { return }
                selectedButton?.isSelected = false
                button.isSelected = true
                selectedButton = button
                onSelect(choice)
            }, for: .primaryActionTriggered)
            button.accessibilityIdentifier = identifier + "." + choice.rawValue
            button.accessibilityLabel = title
            button.accessibilityValue = example

            let sample = label(example, size: 14)
            sample.textColor = .secondaryLabel
            let text = UIStackView(arrangedSubviews: [label(title, size: 15, weight: .semibold), sample])
            text.axis = .vertical
            text.spacing = 4
            let checkmark = UIImageView()
            checkmark.contentMode = .center
            let symbolSize = UIImage.SymbolConfiguration(pointSize: 19, weight: .medium)
            let checked = UIImage(systemName: "checkmark.circle.fill", withConfiguration: symbolSize)
            let unchecked = UIImage(systemName: "circle", withConfiguration: symbolSize)
            button.configurationUpdateHandler = { button in
                checkmark.image = button.isSelected ? checked : unchecked
                checkmark.tintColor = button.isSelected ? .systemBlue : .tertiaryLabel
                if button.isHighlighted {
                    button.backgroundColor = UIColor.systemBlue.withAlphaComponent(0.20)
                } else {
                    button.backgroundColor = button.isSelected ? UIColor.systemBlue.withAlphaComponent(0.10) : .clear
                }
            }
            let row = UIStackView(arrangedSubviews: [text, checkmark])
            row.alignment = .center
            row.spacing = 8
            row.isUserInteractionEnabled = false
            row.accessibilityElementsHidden = true
            row.translatesAutoresizingMaskIntoConstraints = false
            button.addSubview(row)
            NSLayoutConstraint.activate([
                row.topAnchor.constraint(equalTo: button.topAnchor, constant: 11),
                row.bottomAnchor.constraint(equalTo: button.bottomAnchor, constant: -11),
                row.leadingAnchor.constraint(equalTo: button.leadingAnchor, constant: 14),
                row.trailingAnchor.constraint(equalTo: button.trailingAnchor, constant: -14),
                checkmark.widthAnchor.constraint(equalToConstant: 24),
                button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
            ])
            if index > 0 {
                let divider = UIView()
                divider.backgroundColor = .separator
                divider.isUserInteractionEnabled = false
                divider.translatesAutoresizingMaskIntoConstraints = false
                button.addSubview(divider)
                NSLayoutConstraint.activate([
                    divider.leadingAnchor.constraint(equalTo: row.leadingAnchor),
                    divider.trailingAnchor.constraint(equalTo: row.trailingAnchor),
                    divider.topAnchor.constraint(equalTo: button.topAnchor),
                    divider.heightAnchor.constraint(equalToConstant: 1 / max(1, traitCollection.displayScale))
                ])
            }
            choices.addArrangedSubview(button)
        }
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }
}
