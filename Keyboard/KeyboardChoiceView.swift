import UIKit

final class KeyboardChoiceView: KeyboardPanelView {
    private weak var selectedButton: UIButton?

    convenience init(keyboardHeight: KeyboardHeight, onSelect: @escaping (KeyboardHeight) -> Void) {
        self.init(title: "Keyboard Height", identifier: "keyboardHeight", portraitHeight: 300,
                  explanation: "အမြင့်ပြောင်းရင် MBoard ပိတ်ပါမယ်။ ဆက်ရိုက်ဖို့ စာရိုက်တဲ့နေရာကို ပြန်နှိပ်ပါ။ Window အမြင့်နည်းရင်နဲ့ အလျားလိုက်သုံးရင် တိုးနိုင်တဲ့ အမြင့်ကို ကန့်သတ်ထားပါတယ်။",
                  choices: KeyboardHeight.allCases, selected: keyboardHeight, describe: { style in
            switch style {
            case .default: return ("ပုံမှန်", "Keyboard အမြင့်ကို အလိုအလျောက် ချိန်ပေးပါတယ်။")
            case .taller: return ("ပိုမြင့်", "ခလုတ်တွေ ပိုမြင့်လာပြီး စာလုံးအရွယ်အစားက အရင်အတိုင်းပါ။")
            }
        }, onSelect: onSelect)
    }

    convenience init(longPressDelay: LongPressDelay, onSelect: @escaping (LongPressDelay) -> Void) {
        self.init(title: "Long-Press Delay", identifier: "longPressDelay", portraitHeight: 406,
                  explanation: "ခလုတ်ကို ခဏဖိထားရင် မူလအစားထိုးအက္ခရာ ပေါ်ပါမယ်။ ဆက်ဖိထားရင် ရွေးစရာအားလုံး ပေါ်ပါမယ်။ Emoji ဖွင့်တာ၊ Space နဲ့ Cursor ရွှေ့တာ၊ Delete ဆက်တိုက်ဖျက်တာနဲ့ Emoji ပုံစံရွေးတာတွေအတွက်လည်း ဒီအချိန်ကို သုံးပါတယ်။",
                  choices: LongPressDelay.allCases, selected: longPressDelay, describe: { delay in
            switch delay {
            case .short: return ("တို", "ဖိတာကို မြန်မြန်တုံ့ပြန်ပါတယ်။ မူလ Setting ပါ။")
            case .normal: return ("ပုံမှန်", "အရင်က သုံးခဲ့တဲ့ ဖိထားချိန်ပါ။")
            case .long: return ("ရှည်", "တုံ့ပြန်ဖို့ ပိုကြာကြာ ဖိထားရပါတယ်။")
            }
        }, onSelect: onSelect)
    }

    convenience init(hapticMode: HapticMode, fullAccess: Bool, onPrivacy: @escaping () -> Void, onSelect: @escaping (HapticMode) -> Void) {
        let supported = KeyboardHaptics.isSupported
        let message: String
        let path: String?
        let height: CGFloat
        if !supported {
            message = "ဒီစက်မှာ Haptic Feedback မရနိုင်ပါ။"
            path = nil
            height = 275
        } else if fullAccess {
            message = "Allow Full Access ကို ဖွင့်ထားပါတယ်။"
            path = nil
            height = 380
        } else {
            message = "ခလုတ်နှိပ်ရင် တုန်ခါမှုရဖို့ Allow Full Access ကို ဖွင့်ပါ။"
            path = "Settings → General → Keyboard → Keyboards → MBoard"
            height = 396
        }
        self.init(title: "Haptic Feedback", identifier: "haptics", portraitHeight: height,
                  explanation: message, settingsPath: path,
                  choices: supported ? HapticMode.allCases : [], selected: hapticMode, describe: { mode in
            switch mode {
            case .everyKeypress: return ("နှိပ်တိုင်း", "ခလုတ်နှိပ်တာကို MBoard က လက်ခံတိုင်း တစ်ချက် တုန်ခါပါမယ်။")
            case .alternatesOnly: return ("အစားထိုးအက္ခရာအတွက်သာ", "ဖိထားတဲ့ ခလုတ်ရဲ့ မူလအစားထိုးအက္ခရာ ပေါ်လာရင် တစ်ချက် တုန်ခါပါမယ်။")
            case .off: return ("ပိတ်", "စာရိုက်တဲ့အခါ မတုန်ခါပါ။")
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
