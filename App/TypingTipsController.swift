import UIKit

final class TypingTipsController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Typing Tips"
        view.backgroundColor = .systemGroupedBackground

        let scroll = UIScrollView()
        scroll.accessibilityIdentifier = "typingTips"
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)

        let content = UIStackView()
        content.axis = .vertical
        content.spacing = 12
        content.isLayoutMarginsRelativeArrangement = true
        content.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 16, leading: 20, bottom: 24, trailing: 20)
        content.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(content)

        let safeArea = view.safeAreaLayoutGuide
        let fullWidth = content.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor)
        fullWidth.priority = .defaultHigh
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: safeArea.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
            content.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            content.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            content.centerXAnchor.constraint(equalTo: scroll.frameLayoutGuide.centerXAnchor),
            scroll.contentLayoutGuide.widthAnchor.constraint(equalTo: scroll.frameLayoutGuide.widthAnchor),
            content.widthAnchor.constraint(lessThanOrEqualTo: scroll.frameLayoutGuide.widthAnchor),
            content.widthAnchor.constraint(lessThanOrEqualToConstant: 760),
            fullWidth
        ])

        content.addArrangedSubview(heading("မြန်မာ Typing"))
        content.addArrangedSubview(card(
            title: "အစားထိုးအက္ခရာ",
            detail: "ခလုပ်ကို ခဏဖိထားပြီး လွှတ်ရင် အစားထိုးအက္ခရာ ရပါမယ်။ ကြာကြာဖိထားရင် ရွေးချယ်စရာတွေ ရပါမယ်။",
            example: "က → ဥ",
            spokenExample: "က ကို ဖိထားပြီး နေရာမရွှေ့ဘဲ လွှတ်ရင် ဥ ကို ရပါမယ်။",
            identifier: "typingTips.burmese.hold", burmese: true))
        let stacking = card(
            title: "ပါဌ်ဆင့် ရိုက်ရန်",
            detail: "အသတ် ( ် ) ၏ အစားထိုးအက္ခရာဖြစ်သော ( ္ ) ကိုသုံးပါ။ ( Shift + ် ) သို့မဟုတ် ( ် ) ကို ခဏဖိပြီးလွှတ်ပါ။",
            example: "က + ◌္ + က → က္က",
            spokenExample: "က၊ ပါဌ်ဆင့်၊ က ကို အစဉ်လိုက် နှိပ်ရင် က္က ကို ရပါမယ်။",
            identifier: "typingTips.burmese.stacking", burmese: true)
        content.addArrangedSubview(stacking)
        content.setCustomSpacing(24, after: stacking)

        content.addArrangedSubview(heading("English Typing"))
        content.addArrangedSubview(card(
            title: "Move the cursor",
            detail: "Hold Space, then drag left or right to move the cursor.",
            example: "← Space →",
            spokenExample: "Hold Space and drag left or right.",
            identifier: "typingTips.english.cursor"))
        content.addArrangedSubview(card(
            title: "Finish a sentence",
            detail: "Double-tap Space after a word to insert a period and a space.",
            example: "Hello → Hello. ␣",
            spokenExample: "Hello followed by two Space taps becomes Hello, period, space.",
            identifier: "typingTips.english.period"))
    }

    private func heading(_ text: String) -> UILabel {
        let heading = label(text, style: .title2)
        heading.accessibilityTraits.insert(.header)
        return heading
    }

    private func label(_ text: String, style: UIFont.TextStyle = .body) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        return label
    }

    private func card(title: String, detail: String, example: String, spokenExample: String,
                      identifier: String, burmese: Bool = false) -> UIView {
        let body = label(detail)
        body.textColor = .secondaryLabel
        if burmese {
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 6
            body.attributedText = NSAttributedString(string: detail, attributes: [.paragraphStyle: paragraph])
        }
        let sequence = label(example, style: .title3)
        sequence.textColor = .systemBlue
        let card = UIStackView(arrangedSubviews: [label(title, style: .headline), body, sequence])
        card.axis = .vertical
        card.spacing = 8
        card.isLayoutMarginsRelativeArrangement = true
        card.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
        card.backgroundColor = .secondarySystemGroupedBackground
        card.layer.cornerRadius = 14
        card.layer.cornerCurve = .continuous
        card.isAccessibilityElement = true
        card.accessibilityIdentifier = identifier
        card.accessibilityLabel = title + ". " + detail + " " + spokenExample
        return card
    }
}
