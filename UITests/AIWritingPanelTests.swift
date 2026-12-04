import XCTest
import UIKit

@MainActor
final class AIWritingPanelTests: XCTestCase {
    private let context = HostContext(document: UUID(), before: "prefix ", after: " suffix", selection: "မနက်ဖြန် လာပါမယ်")

    private func buttonAndText(in panel: AIWritingPanel) throws -> (UIButton, UITextView) {
        let stack = try XCTUnwrap(panel.subviews.first as? UIStackView)
        return (try XCTUnwrap(stack.arrangedSubviews.last as? UIButton),
                try XCTUnwrap(stack.arrangedSubviews.compactMap { $0 as? UITextView }.first))
    }

    func testPreviewRequiresSeparateReplaceAndChecksSelectionAgain() async throws {
        var requests = 0
        let panel = AIWritingPanel(context: context, problem: nil, provider: .claude) { input, _, _ in
            XCTAssertEqual(input, "မနက်ဖြန် လာပါမယ်")
            requests += 1
            return "I'll come tomorrow."
        }
        var replacements: [String] = []
        var valid = true
        var closed = false
        panel.canUseSelection = { valid }
        panel.onReplace = { replacements.append($0) }
        panel.onClose = { closed = true }
        let (action, text) = try buttonAndText(in: panel)
        XCTAssertEqual(requests, 0)
        XCTAssertEqual(text.text, context.selection)
        action.sendActions(for: .touchUpInside)
        for _ in 0..<100 where !action.isEnabled { await Task.yield() }
        XCTAssertEqual(text.text, "I'll come tomorrow.")
        XCTAssertEqual(requests, 1)
        XCTAssertTrue(replacements.isEmpty)
        action.sendActions(for: .touchUpInside)
        XCTAssertEqual(replacements, ["I'll come tomorrow."])
        valid = false
        action.sendActions(for: .touchUpInside)
        XCTAssertTrue(closed)
        XCTAssertEqual(replacements.count, 1)
    }

    func testClaudePreviewsAllThreeModesBeforeEditingText() async throws {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [ClaudeFixture.self]
        let session = URLSession(configuration: config)
        defer { session.invalidateAndCancel() }
        let source = "မနက်ဖြန် ဆိုင်ဖွင့်လား"
        let field = UITextView()
        for (index, expected) in ["พรุ่งนี้ร้านเปิดไหม", "Is the shop open tomorrow?", "မနက်ဖြန် ဆိုင်ဖွင့်ပါသလား။"].enumerated() {
            field.text = "A " + source + " B"
            field.selectedRange = NSRange(location: 2, length: source.utf16.count)
            let original = field.text
            let selection = HostContext(document: UUID(), before: "A ", after: " B", selection: source)
            let panel = AIWritingPanel(context: selection, problem: nil, provider: .claude) { input, mode, tone in
                try await AIWriting.generate(input, mode: mode, tone: tone, provider: .claude,
                                             key: mode.rawValue, session: session)
            }
            panel.canUseSelection = { true }
            panel.onReplace = { field.insertText($0) }
            let (action, preview) = try buttonAndText(in: panel)
            let stack = try XCTUnwrap(panel.subviews.first as? UIStackView)
            let header = try XCTUnwrap(stack.arrangedSubviews.first as? UIStackView)
            let modes = try XCTUnwrap(header.arrangedSubviews.first as? UISegmentedControl)
            modes.selectedSegmentIndex = index
            modes.sendActions(for: .valueChanged)
            XCTAssertTrue(action.currentTitle?.contains("Claude") == true)
            action.sendActions(for: .touchUpInside)
            let ready = expectation(for: NSPredicate { _, _ in action.isEnabled }, evaluatedWith: nil)
            await fulfillment(of: [ready], timeout: 5)
            XCTAssertEqual(preview.text, expected)
            XCTAssertEqual(field.text, original)
            action.sendActions(for: .touchUpInside)
            XCTAssertEqual(field.text, "A " + expected + " B")
        }
    }

    func testCancelledRequestCannotOfferAReplacement() async throws {
        var pending: CheckedContinuation<String, Never>?
        let panel = AIWritingPanel(context: context, problem: nil, provider: .claude) { _, _, _ in
            await withCheckedContinuation { pending = $0 }
        }
        panel.canUseSelection = { true }
        panel.onReplace = { _ in XCTFail("Cancelled preview") }
        let (action, text) = try buttonAndText(in: panel)
        action.sendActions(for: .touchUpInside)
        for _ in 0..<100 where pending == nil { await Task.yield() }
        let response = try XCTUnwrap(pending)
        panel.cancel()
        response.resume(returning: "obsolete")
        await Task.yield()
        XCTAssertEqual(text.text, context.selection)
        XCTAssertFalse(action.isEnabled)
    }
}
