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
        let panel = AIWritingPanel(context: context, problem: nil) { input, _, _ in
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

    func testCancelledRequestCannotOfferAReplacement() async throws {
        var pending: CheckedContinuation<String, Never>?
        let panel = AIWritingPanel(context: context, problem: nil) { _, _, _ in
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
