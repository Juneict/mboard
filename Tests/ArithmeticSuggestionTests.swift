import Foundation
import XCTest
@testable import MBoardCore

final class ArithmeticSuggestionTests: XCTestCase {
    private func caret(_ before: String, after: String = "", selection: String? = nil) -> HostContext {
        HostContext(document: UUID(), before: before, after: after, selection: selection)
    }

    func testResultsKeepTheTypedEquationAndUseItsFirstDigitScript() {
        for (input, answer) in [
            ("12+7=", "19"), ("12-7=", "5"), ("12*7=", "84"), ("12/3=", "4"),
            ("၁၂+၇=", "၁၉"), ("၇-၁၂=", "-၅"), ("၁၂×၇=", "၈၄"), ("၁၂÷၃=", "၄"),
            ("၀.၁ + 0.2 =", "၀.၃"), ("1+၂=", "3"), ("-၂ * -၃=", "၆"),
            ("10/4=", "2.5"), ("1/3=", "0.333333333333"), ("၀/၇=", "၀"),
            ("999999999999*999999999999=", "999999999998000000000001"),
            ("0.00000000001/100000000000=", "0.0000000000000000000001")
        ] {
            let calculation = ArithmeticSuggestion(at: caret("Lunch is " + input, after: ", today"))
            XCTAssertEqual(calculation?.completions.map(\.title), [input + answer, answer], input)
        }
    }

    func testRequiresACompleteStandaloneCalculationAtTheCaret() {
        for input in ["12+7", "7=", "1+=", "1/၀=", "1+2*3=", "1 + 2 * 3=", "1 +2*3=", "1^2+3=",
                      "abc12+7=", "1.2.3+4=", "1,000+2=", "12+7= ", "၁၂+၇==",
                      String(repeating: "1", count: 75) + "+2=", "1234567890123+2="] {
            XCTAssertNil(ArithmeticSuggestion(at: caret(input)), input)
        }
        XCTAssertNil(ArithmeticSuggestion(at: caret("12+7=", after: "8")))
        XCTAssertNil(ArithmeticSuggestion(at: caret("12+7=", selection: "text")))
        XCTAssertNil(ArithmeticSuggestion(at: HostContext(document: nil, before: "12+7=", after: nil, selection: nil)))
        XCTAssertEqual(ArithmeticSuggestion(at: caret("Lunch (“၁၂+၇=", after: "”)"))?.answer, "၁၉")
        XCTAssertEqual(ArithmeticSuggestion(at: caret("12+7= ၆/၂="))?.answer, "၃")
    }
}
