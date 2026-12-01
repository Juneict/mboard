import Foundation
import XCTest
@testable import MBoardCore

final class TextReplacementTests: XCTestCase {
    private let document = UUID()
    private func context(_ before: String?, _ after: String? = "", selection: String? = nil) -> HostContext {
        HostContext(document: document, before: before, after: after, selection: selection)
    }

    func testCompleteShortcutsAcrossScriptsDigitsAndPunctuation() {
        let replacements = TextReplacements([
            .init(input: "omw", replacement: "On my way!"),
            .init(input: "addr1", replacement: "123 Example Street"),
            .init(input: ";mail", replacement: "person@example.test"),
            .init(input: "မဂ", replacement: "မင်္ဂလာပါ 🙏🏽"),
            .init(input: "brb", replacement: "ခဏစောင့်ပါ")
        ])
        for (before, after, expected) in [("omw", "", "On my way!"), ("say Omw", ")", "On my way!"),
                                          ("(OMW", ", next", "On my way!"),
                                          ("send addr1", "", "123 Example Street"),
                                          ("send ;mail", "!", "person@example.test"),
                                          ("မဂ", "", "မင်္ဂလာပါ 🙏🏽"), ("brb", "", "ခဏစောင့်ပါ")] {
            let matches = replacements.matches(at: context(before, after))
            XCTAssertEqual(matches.first?.replacement, expected, before)
            XCTAssertTrue(before.hasSuffix(matches.first?.input ?? "missing"))
        }
        for (before, after) in [("om", ""), ("xomw", ""), ("omw ", ""), ("omw", "ord"),
                                 ("x@omw", ""), ("https://omw", ""), ("omw", "@example.test"),
                                 ("omw", "_suffix"), ("omw", "၁")] {
            XCTAssertTrue(replacements.matches(at: context(before, after)).isEmpty, before + "|" + after)
        }
    }

    func testHiddenContextSelectionsAndUnknownDocumentsAreExcluded() {
        let replacements = TextReplacements([.init(input: "omw", replacement: "On my way!")])
        XCTAssertTrue(replacements.matches(at: context(nil)).isEmpty)
        // UIKit commonly reports nil after the caret at the document's end.
        XCTAssertEqual(replacements.matches(at: context("omw", nil)).first?.replacement, "On my way!")
        XCTAssertTrue(replacements.matches(at: context("omw", selection: "selected")).isEmpty)
        XCTAssertTrue(replacements.matches(at: HostContext(document: nil, before: "omw", after: "", selection: nil)).isEmpty)
    }

    func testMixedLexiconFiltersIdentityEntriesAndRanksDeterministically() {
        let entries: [TextReplacements.Entry] = [
            .init(input: "Alice", replacement: "Alice"), .init(input: "word", replacement: "word"),
            .init(input: "", replacement: "empty"), .init(input: "blank", replacement: ""),
            .init(input: "two words", replacement: "phrase"),
            .init(input: "sig", replacement: "first"), .init(input: "sig", replacement: "first"),
            .init(input: "SIG", replacement: "UPPER"), .init(input: "Sig", replacement: "Title"),
            .init(input: "iphone", replacement: "iPhone")
        ]
        let replacements = TextReplacements(entries)
        XCTAssertTrue(replacements.matches(at: context("Alice")).isEmpty)
        XCTAssertTrue(replacements.matches(at: context("word")).isEmpty)
        XCTAssertEqual(replacements.matches(at: context("iphone")).first?.replacement, "iPhone")
        XCTAssertEqual(replacements.matches(at: context("SIG")).first?.replacement, "UPPER")
        XCTAssertEqual(replacements.matches(at: context("sig")).first?.replacement, "first")
        XCTAssertEqual(replacements.matches(at: context("sIg")).count, 2)
        XCTAssertEqual(replacements.matches(at: context("sIg")), TextReplacements(entries.reversed()).matches(at: context("sIg")))
    }

    func testBoundsAndLongestCompleteShortcut() {
        let replacements = TextReplacements([
            .init(input: "mail", replacement: "short"), .init(input: ";mail", replacement: "long"),
            .init(input: String(repeating: "x", count: 65), replacement: "too long"),
            .init(input: "a" + String(repeating: "\u{0301}", count: 300), replacement: "too many marks")
        ])
        XCTAssertEqual(replacements.matches(at: context("say ;mail")).first?.replacement, "long")
        XCTAssertTrue(replacements.matches(at: context(String(repeating: "x", count: 65))).isEmpty)
        XCTAssertTrue(replacements.matches(at: context("a" + String(repeating: "\u{0301}", count: 300))).isEmpty)
        XCTAssertTrue(replacements.matches(at: context(String(repeating: "x", count: 10_000) + "mail")).isEmpty)
        XCTAssertEqual(replacements.matches(at: context(String(repeating: "x", count: 10_000) + " mail")).first?.replacement, "short")
    }

    func testKeepingShortcutRequiresTheUnchangedCaretAndDoesNotLearn() {
        let original = context("say addr1")
        let keep = Completion(title: "addr1", suffix: "", action: .keepShortcut("addr1"))
        XCTAssertTrue(keep.keepsSpelling)
        XCTAssertFalse(keep.learned)
        XCTAssertTrue(keep.confirmed(from: original, to: original))
        XCTAssertFalse(keep.confirmed(from: original, to: context("say addr1 ")))
        XCTAssertFalse(keep.confirmed(from: original, to: context("say addr1", selection: "selected")))
        XCTAssertFalse(keep.confirmed(from: original, to: HostContext(document: UUID(), before: "say addr1", after: "", selection: nil)))
    }
}
