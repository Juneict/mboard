import UIKit

/// Uses the same palette as the extension, leaving the toolbar on the app's native backdrop.
final class ThemePreviewCell: UITableViewCell {
    private let preview: ThemePreviewView

    init(theme: KeyboardTheme) {
        preview = ThemePreviewView(theme: theme)
        super.init(style: .default, reuseIdentifier: nil)
        selectionStyle = .none
        isAccessibilityElement = true
        preview.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(preview)
        NSLayoutConstraint.activate([
            preview.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            preview.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            preview.topAnchor.constraint(equalTo: contentView.topAnchor),
            preview.bottomAnchor.constraint(equalTo: contentView.bottomAnchor)
        ])
        accessibilityLabel = preview.accessibilityLabel
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    func display(_ theme: KeyboardTheme, draftImage: UIImage? = nil) {
        preview.display(theme, draftImage: draftImage)
        accessibilityLabel = preview.accessibilityLabel
    }
}

final class ThemePreviewView: UIView {
    private let backdrop = ThemePhotoBackdrop()
    private let keys = UIStackView()
    private let letters = UIStackView()
    private let hint = UILabel()
    private let symbols = UILabel()
    private let language = UILabel()
    private let space = UILabel()
    private let enter = UILabel()

    init(theme: KeyboardTheme) {
        super.init(frame: .zero)
        isAccessibilityElement = true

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
        toolbar.heightAnchor.constraint(equalToConstant: 39).isActive = true

        keys.axis = .vertical
        keys.spacing = 5
        keys.isLayoutMarginsRelativeArrangement = true
        letters.spacing = 4
        letters.distribution = .fillEqually
        func configure(_ key: UILabel, text: String) {
            key.text = text
            key.textAlignment = .center
            key.font = .systemFont(ofSize: 19)
            key.adjustsFontSizeToFitWidth = true
            key.layer.cornerRadius = 6
            key.clipsToBounds = true
        }
        for value in ["ဆ", "တ", "န", "မ", "အ", "ပ", "က", "င", "သ", "စ"] {
            let cap = UILabel()
            configure(cap, text: value)
            letters.addArrangedSubview(cap)
            if value == "က" {
                hint.text = "ဥ"
                hint.font = .systemFont(ofSize: 9)
                hint.translatesAutoresizingMaskIntoConstraints = false
                cap.addSubview(hint)
                NSLayoutConstraint.activate([hint.topAnchor.constraint(equalTo: cap.topAnchor, constant: 1),
                                             hint.trailingAnchor.constraint(equalTo: cap.trailingAnchor, constant: -2)])
            }
        }
        configure(symbols, text: "?၁၂၃")
        configure(language, text: "abc")
        configure(space, text: "မြန်မာ")
        configure(enter, text: "↵")
        let lower = UIStackView(arrangedSubviews: [symbols, language, space, enter])
        lower.spacing = 4
        for cap in [symbols, language, enter] {
            cap.widthAnchor.constraint(equalTo: lower.widthAnchor, multiplier: 0.16).isActive = true
        }
        for row in [letters, lower] {
            keys.addArrangedSubview(row)
            row.heightAnchor.constraint(equalToConstant: 38).isActive = true
        }
        keys.insertSubview(backdrop, at: 0)
        backdrop.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            backdrop.leadingAnchor.constraint(equalTo: keys.leadingAnchor),
            backdrop.trailingAnchor.constraint(equalTo: keys.trailingAnchor),
            backdrop.topAnchor.constraint(equalTo: keys.topAnchor),
            backdrop.bottomAnchor.constraint(equalTo: keys.bottomAnchor)
        ])
        let stack = UIStackView(arrangedSubviews: [toolbar, keys])
        stack.axis = .vertical
        stack.accessibilityElementsHidden = true
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        display(theme)
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    func display(_ theme: KeyboardTheme, draftImage: UIImage? = nil) {
        let palette = theme.palette
        accessibilityLabel = theme.title + " keyboard preview"
        keys.overrideUserInterfaceStyle = theme.style
        keys.backgroundColor = theme == .system ? .systemGray4 : palette.canvas
        backdrop.display(theme, draftImage: draftImage)
        let inset = theme.extraVerticalInset
        keys.directionalLayoutMargins = .init(top: 5 + inset, leading: 5, bottom: 6 + inset, trailing: 5)
        let ink = palette.customInk ?? .label
        for case let cap as UILabel in letters.arrangedSubviews {
            cap.backgroundColor = palette.characterFill
            cap.textColor = ink
            cap.layer.borderWidth = palette.hidesCharacterCaps && UIAccessibility.buttonShapesEnabled ? 1 : 0
            cap.layer.borderColor = ink.resolvedColor(with: keys.traitCollection).cgColor
        }
        hint.textColor = palette.customInk ?? .secondaryLabel
        for cap in [symbols, language, space, enter] { cap.textColor = ink }
        symbols.backgroundColor = palette.modifier
        language.backgroundColor = palette.accent
        space.backgroundColor = palette.letter
        enter.backgroundColor = palette.modifier
    }
}
