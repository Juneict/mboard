import Foundation

/// A single binary expression ending at the caret in ordinary text.
struct ArithmeticSuggestion {
    let expression: String
    let answer: String

    private static let digits = Array("၀၁၂၃၄၅၆၇၈၉")
    private static let locale = Locale(identifier: "en_US_POSIX")
    private static let pattern: NSRegularExpression = {
        let number = #"([+-]?[0-9၀-၉]+(?:\.[0-9၀-၉]+)?)"#
        return try! NSRegularExpression(pattern:
            #"(?:^|[\s(\[\{“‘"'])("# + number + #" *([+*/×÷-]) *"# + number + #" *=)\z"#)
    }()

    init?(at context: HostContext) {
        guard context.document != nil, context.selection?.isEmpty != false,
              let before = context.before, before.last == "=",
              context.after?.first.map({ $0.isWhitespace || ".,!?;:)]}”’\"'၊။".contains($0) }) ?? true
        else { return nil }

        // Keep matching bounded and reject a match starting at an artificial edge.
        let window = before.suffix(65)
        let text = String(window)
        guard let match = Self.pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              let equation = Range(match.range(at: 1), in: text),
              equation.lowerBound != text.startIndex || window.startIndex == before.startIndex,
              match.range(at: 1).length <= 64 else { return nil }
        // Do not offer the last operation of a longer, space-separated calculation.
        let prefix = text[..<equation.lowerBound]
        if prefix.last == " " || prefix.last == "\t" {
            let preceding = prefix.reversed().first { $0 != " " && $0 != "\t" }
            let startsWithSign = text[equation].first == "+" || text[equation].first == "-"
            if preceding.map({ "+-*/×÷^%".contains($0) }) == true
                || (startsWithSign && preceding?.isNumber == true)
                || (preceding == nil && window.startIndex != before.startIndex) { return nil }
        }

        func capture(_ index: Int) -> Substring { text[Range(match.range(at: index), in: text)!] }
        func operand(_ source: Substring) -> Decimal? {
            guard source.filter(\.isNumber).count <= 12 else { return nil }
            let ascii = source.map { $0.wholeNumberValue.map(String.init) ?? String($0) }.joined()
            return Decimal(string: ascii, locale: Self.locale)
        }
        let first = capture(2)
        guard let left = operand(first), let right = operand(capture(4)) else { return nil }
        let result: String
        switch capture(3) {
        case "+": result = NSDecimalNumber(decimal: left + right).stringValue
        case "-": result = NSDecimalNumber(decimal: left - right).stringValue
        case "*", "×": result = NSDecimalNumber(decimal: left * right).stringValue
        case "/", "÷":
            guard right != 0 else { return nil }
            let formatter = NumberFormatter()
            formatter.locale = Self.locale
            formatter.numberStyle = .decimal
            formatter.usesGroupingSeparator = false
            formatter.usesSignificantDigits = true
            formatter.maximumSignificantDigits = 12
            guard let formatted = formatter.string(from: NSDecimalNumber(decimal: left / right)) else { return nil }
            result = formatted
        default: return nil
        }
        expression = String(text[equation])
        if let firstDigit = first.first(where: \.isNumber), Self.digits.contains(firstDigit) {
            answer = String(result.map { $0.wholeNumberValue.map { Self.digits[$0] } ?? $0 })
        } else {
            answer = result
        }
    }

    var completions: [Completion] {
        [Completion(title: expression + answer, suffix: answer, action: .equation),
         Completion(title: answer, suffix: "", action: .arithmeticResult(TextReplacementMatch(input: expression, replacement: answer)))]
    }
}
