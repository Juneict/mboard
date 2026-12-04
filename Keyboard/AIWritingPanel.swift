import UIKit

/// Reject redirects so the API key and the selection only go to the displayed provider.
private final class WritingSessionDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

@MainActor
final class AIWritingPanel: UIView {
    let context: HostContext
    var canUseSelection: () -> Bool = { false }
    var onReplace: (String) -> Void = { _ in }
    var onClose: () -> Void = {}

    private let mode = UISegmentedControl(items: WritingMode.allCases.map(\.title))
    private let tone = UISegmentedControl(items: WritingTone.allCases.map(\.title))
    private let message = UITextView()
    private let action = UIButton(type: .system)
    private var request: Task<Void, Never>?
    private var result: String?
    typealias Generate = (String, WritingMode, WritingTone) async throws -> String
    private let generate: Generate
    private let provider: WritingProvider
    private let source: String

    init(context: HostContext, problem: String?, provider: WritingProvider, generate: Generate? = nil) {
        self.provider = provider
        self.generate = generate ?? { source, mode, tone in
            try await Self.generatePreview(source, mode, tone, provider: provider)
        }
        self.context = context
        source = context.selection ?? ""
        super.init(frame: .zero)
        backgroundColor = .systemBackground
        let close = UIButton(type: .close)
        close.accessibilityLabel = "ပိတ်မယ်"
        close.addAction(UIAction { [weak self] _ in self?.onClose() }, for: .touchUpInside)
        mode.selectedSegmentIndex = WritingMode.allCases.firstIndex { $0.rawValue == UserDefaults.standard.string(forKey: "aiWritingMode") } ?? 0
        tone.selectedSegmentIndex = WritingTone.allCases.firstIndex { $0.rawValue == UserDefaults.standard.string(forKey: "aiWritingTone") } ?? 0
        for control in [mode, tone] {
            control.addAction(UIAction { [weak self] _ in self?.showSource() }, for: .valueChanged)
        }
        mode.accessibilityLabel = "ဘာသာစကား"
        tone.accessibilityLabel = "လေသံ"
        action.addAction(UIAction { [weak self] _ in self?.performAction() }, for: .touchUpInside)
        action.accessibilityIdentifier = "aiWritingAction"
        action.configuration = .tinted()
        message.isEditable = false
        message.isSelectable = false
        message.font = .preferredFont(forTextStyle: .body)
        message.adjustsFontForContentSizeCategory = true
        message.accessibilityIdentifier = "aiWritingText"
        let header = UIStackView(arrangedSubviews: [mode, close])
        header.spacing = 8
        close.widthAnchor.constraint(equalToConstant: 36).isActive = true
        let stack = UIStackView(arrangedSubviews: [header, tone, message, action])
        stack.axis = .vertical
        stack.spacing = 4
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -4)
        ])
        showSource()
        if let problem {
            mode.isEnabled = false
            tone.isHidden = true
            action.isHidden = true
            display(problem)
        }
    }

    required init?(coder: NSCoder) { fatalError("Programmatic view") }

    func cancel() {
        request?.cancel()
        request = nil
    }

    private func display(_ text: String) {
        message.text = text
        message.setContentOffset(.zero, animated: false)
    }

    private func showSource() {
        cancel()
        result = nil
        display(source)
        action.setTitle(provider.name + " သို့ပို့ပြီး Preview ကြည့်မယ်", for: .normal)
        action.isEnabled = true
    }

    nonisolated static func generatePreview(_ source: String, _ target: WritingMode, _ tone: WritingTone, provider: WritingProvider) async throws -> String {
        try Task.checkCancellation()
        guard let key = KeyboardPreferences.apiKey(for: provider) else { throw AIWriting.Failure.credential }
        let session = URLSession(configuration: .ephemeral, delegate: WritingSessionDelegate(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        return try await AIWriting.generate(source, mode: target, tone: tone, provider: provider, key: key, session: session)
    }

    private func performAction() {
        guard canUseSelection() else { onClose(); return }
        if let result { onReplace(result); return }
        let target = WritingMode.allCases[mode.selectedSegmentIndex]
        let style = WritingTone.allCases[tone.selectedSegmentIndex]
        UserDefaults.standard.set(target.rawValue, forKey: "aiWritingMode")
        UserDefaults.standard.set(style.rawValue, forKey: "aiWritingTone")
        action.isEnabled = false
        action.setTitle("Preview ပြင်ဆင်နေပါတယ်…", for: .normal)
        request = Task { [weak self, source, generate] in
            do {
                let text = try await generate(source, target, style)
                guard !Task.isCancelled, let self else { return }
                guard canUseSelection() else { onClose(); return }
                result = text
                display(text)
                action.setTitle("အစားထိုးမယ်", for: .normal)
                UIAccessibility.post(notification: .layoutChanged, argument: message)
            } catch {
                guard !Task.isCancelled, let self else { return }
                guard canUseSelection() else { onClose(); return }
                display((error as? AIWriting.Failure)?.localizedDescription ?? "အင်တာနက် ချိတ်ဆက်မှုကို စစ်ပြီး ပြန်စမ်းပါ။")
                action.setTitle("Preview ပြန်တောင်းမယ်", for: .normal)
            }
            self?.action.isEnabled = true
        }
    }
}
