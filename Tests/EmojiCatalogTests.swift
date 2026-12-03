import XCTest
@testable import MBoardCore

final class EmojiCatalogTests: XCTestCase {
    private func catalog(version: Double = 17) throws -> EmojiCatalog {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let tsv = try String(contentsOf: root.appendingPathComponent("Keyboard/Resources/Emoji.tsv"), encoding: .utf8)
        return EmojiCatalog(tsv: tsv, maximumVersion: version)
    }

    func testCommonQueriesFindIntendedEmojiWithoutSubstringNoise() throws {
        let catalog = try catalog()
        func matches(_ query: String) -> [String] { catalog.matches(query).map(\.glyph) }
        XCTAssertTrue(matches("happy").contains("😊"))
        XCTAssertTrue(matches("thanks").contains("🙏"))
        XCTAssertTrue(matches("THANK YOU").contains("🙏"))
        XCTAssertTrue(matches("love").contains("❤️"))
        XCTAssertFalse(matches("love").contains("🇸🇮"))
        XCTAssertTrue(matches("lol").contains("😂"))
        XCTAssertFalse(matches("lol").contains("🍭"))
        XCTAssertTrue(matches("ကြောင်").contains("🐱"))
        XCTAssertTrue(matches("ကျေးဇူး").contains("🙏"))
        XCTAssertEqual(matches("🩷"), ["🩷"])
        XCTAssertEqual(matches("  "), [])
        XCTAssertTrue(catalog.matches("hand").allSatisfy { !$0.hasSkinTone })
    }

    func testCategoriesHaveFixedOrderAndContainEveryBaseEmojiOnce() throws {
        let catalog = try catalog()
        XCTAssertEqual(catalog.categories.map(\.name), ["Smileys & Emotion", "People & Body", "Animals & Nature",
                       "Food & Drink", "Travel & Places", "Activities", "Objects", "Symbols", "Flags"])
        let glyphs = catalog.categories.flatMap { $0.items.map(\.glyph) }
        XCTAssertEqual(Set(glyphs), Set(catalog.items.filter { !$0.hasSkinTone }.map(\.glyph)))
        XCTAssertEqual(Set(glyphs).count, glyphs.count)
        for category in catalog.categories {
            let common = EmojiCatalog.everydayGlyphs.filter(Set(category.items.map(\.glyph)).contains)
            XCTAssertEqual(category.items.prefix(common.count).map(\.glyph), common)
        }
    }

    func testVersionFilteringAppliesToSearchRecentsAndToneVariants() throws {
        let old = try catalog(version: 14)
        let modern = try catalog()
        XCTAssertFalse(old.items.contains { $0.glyph == "🩷" })
        XCTAssertTrue(modern.items.contains { $0.glyph == "🩷" })
        XCTAssertTrue(old.matches("pink heart").isEmpty)
        XCTAssertTrue(old.recent(glyphs: ["🩷"]).isEmpty)
        let handshake = try XCTUnwrap(old.items.first { $0.glyph == "🤝" })
        XCTAssertGreaterThan(old.variants(for: handshake).count, 5)
        XCTAssertTrue(old.variants(for: handshake).allSatisfy { $0.version <= 14 })
    }

    func testSavedRecentsKeepToneAndOrderWithoutDuplicatesOrUnknownEntries() throws {
        let catalog = try catalog()
        let saved = catalog.recent(glyphs: ["invalid", "👍🏽", "❤️", "👍🏽", "😂"])
        XCTAssertEqual(saved.map(\.glyph), ["👍🏽", "❤️", "😂"])
        XCTAssertEqual(catalog.recent(glyphs: catalog.items.prefix(50).map(\.glyph)).count, EmojiRecents.capacity)
    }

    func testRecentsPromoteReusedEmojiAndDropTheOldestAtCapacity() throws {
        let catalog = try catalog()
        let glyphs = Array(EmojiCatalog.everydayGlyphs.prefix(8))
        var recents = catalog.recentHistory(from: glyphs)
        recents.record(recents.newestFirst.last!)
        let next = try XCTUnwrap(catalog.recent(glyphs: ["👍🏽"]).first)
        recents.record(next)
        recents.record(next)
        XCTAssertEqual(recents.newestFirst.map(\.glyph), [next.glyph, glyphs[7]] + glyphs.prefix(6))
    }

    func testFixedSlotHistoryMigratesInLastUsedOrder() throws {
        let catalog = try catalog()
        let saved = ["slots": ["😂", "👍🏽", "❤️"], "newestFirst": ["❤️", "unknown", "👍🏽", "❤️"]]
        XCTAssertEqual(catalog.recentHistory(from: saved).newestFirst.map(\.glyph), ["❤️", "👍🏽", "😂"])
    }
}
