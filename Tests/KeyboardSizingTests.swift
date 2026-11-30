import XCTest
@testable import MBoardCore

final class KeyboardSizingTests: XCTestCase {
    private func sizing(pad: Bool = true, width: CGFloat = 1032, height: CGFloat = 1376,
                        compact: Bool = false, language: Language = .burmese, numbers: Bool = false) -> KeyboardSizing {
        KeyboardSizing(isPad: pad, width: width, availableHeight: height, compact: compact,
                       language: language, numberRow: numbers)
    }

    func testPhonesAndNarrowOrShortTabletWindowsKeepExistingSizes() {
        for language in [Language.english, .burmese] {
            for numbers in [false, true] {
                let expected: CGFloat = 275 + (numbers ? (language == .english ? 58 : 47) : 0)
                for value in [sizing(pad: false, language: language, numbers: numbers),
                              sizing(width: 430, language: language, numbers: numbers),
                              sizing(width: 600, language: language, numbers: numbers),
                              sizing(height: 500, language: language, numbers: numbers),
                              sizing(height: 0, language: language, numbers: numbers)] {
                    XCTAssertEqual(value.typingHeight, expected)
                    XCTAssertEqual(value.keyScale, 1)
                }
                let compact = sizing(compact: true, language: language, numbers: numbers)
                XCTAssertEqual(compact.typingHeight, numbers ? 223 : 199)
                XCTAssertEqual(compact.keyScale, 1)
            }
        }
    }

    func testFullWidthTabletsEnlargeTargetsAndLabelsGradually() {
        let mini = sizing(width: 744, height: 1133)
        let large = sizing()
        XCTAssertGreaterThan(mini.typingHeight, 300)
        XCTAssertGreaterThan(large.typingHeight, mini.typingHeight)
        XCTAssertGreaterThan(large.keyScale, mini.keyScale)
        XCTAssertGreaterThan(mini.keyScale, 1)
        XCTAssertLessThanOrEqual(large.keyScale, 1.3)
        XCTAssertEqual(sizing(width: 1600).typingHeight, large.typingHeight)
    }

    func testNumberRowPreservesEnlargedLetterHeightWithRoomAvailable() {
        for language in [Language.english, .burmese] {
            let plain = sizing(language: language)
            let numbers = sizing(language: language, numbers: true)
            let rows: CGFloat = language == .english ? 4 : 5
            // Toolbar, its two adjacent gaps, bottom inset and inter-key gaps.
            let fixed: CGFloat = KeyboardSizing.toolbarHeight + 2 * KeyboardSizing.rowSpacing + 4
            let plainKey = (plain.typingHeight - fixed - (rows - 2) * KeyboardSizing.rowSpacing) / rows
            let numberKey = (numbers.typingHeight - fixed - (rows - 1) * KeyboardSizing.rowSpacing) / (rows + 1)
            XCTAssertEqual(numberKey, plainKey, accuracy: 0.5)
            XCTAssertEqual(numbers.keyScale, plain.keyScale)
        }
    }

    func testShorterTabletScenesLeaveRoomForHostAndEmojiSearch() {
        for height: CGFloat in [820, 900, 1032] {
            for language in [Language.english, .burmese] {
                for numbers in [false, true] {
                    let value = sizing(width: 1376, height: height, language: language, numbers: numbers)
                    let withSearch = KeyboardSizing.topInset + value.typingHeight
                        + KeyboardSizing.emojiSearchResultsHeight - KeyboardSizing.toolbarHeight
                    XCTAssertLessThanOrEqual(withSearch, height * 0.55 + 0.01)
                    XCTAssertGreaterThanOrEqual(value.keyScale, 1)
                }
            }
        }
    }
}
