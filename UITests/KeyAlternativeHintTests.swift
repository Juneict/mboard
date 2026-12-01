import CoreText
import UIKit
import XCTest

#if targetEnvironment(simulator)
@MainActor
final class KeyAlternativeHintTests: XCTestCase {
    /// Render labels separately on a padded, transparent surface. Checking the
    /// pixels catches fallback-glyph clipping that UILabel.frame cannot reveal.
    private func ink(of label: UILabel, in key: KeyButton, minimumAlpha: UInt8 = 0) throws -> CGRect {
        let labels = key.subviews.compactMap { $0 as? UILabel }
        let hidden = labels.map(\.isHidden)
        labels.forEach { $0.isHidden = $0 !== label }
        defer { for (label, state) in zip(labels, hidden) { label.isHidden = state } }
        let padding: CGFloat = 20, scale: CGFloat = 3
        let width = Int((key.bounds.width + padding * 2) * scale)
        let height = Int((key.bounds.height + padding * 2) * scale)
        let context = try XCTUnwrap(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                             bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                                             bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: scale, y: -scale)
        context.translateBy(x: padding, y: padding)
        key.layer.render(in: context)
        let bytes = try XCTUnwrap(context.data).assumingMemoryBound(to: UInt8.self)
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0..<height {
            // Muted, scaled hints have faint antialiased dotted-circle pixels,
            // especially at iPad's 2× backing scale. They still belong to the glyph.
            for x in 0..<width where bytes[(y * width + x) * 4 + 3] > minimumAlpha {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        XCTAssertGreaterThanOrEqual(maxX, minX, "Missing glyph: \(label.text ?? "")")
        return CGRect(x: CGFloat(minX) / scale - padding, y: CGFloat(minY) / scale - padding,
                      width: CGFloat(maxX - minX + 1) / scale, height: CGFloat(maxY - minY + 1) / scale)
    }

    func testAllDefaultHintsKeepTheirFullGlyphsInsideKeys() throws {
        let keys = KeyboardLayout.letters(.burmese, shift: false).flatMap { $0 }
            + KeyboardLayout.letters(.english, shift: false).flatMap { $0 }
            + KeyboardLayout.letters(.english, shift: true).flatMap { $0 }
            + KeyboardLayout.numberKeys(.burmese, punctuation: false)
            + [KeyboardLayout.period, KeyboardLayout.burmesePeriod]
        for (width, height, scale) in [(CGFloat(28), CGFloat(41), CGFloat(1)), (39, 43, 1), (70, 24, 1), (95, 60, 1.3)] {
            for letter in keys where !letter.alternatives.isEmpty {
                let description = "\(letter.text), \(width) × \(height), scale \(scale)"
                let key = KeyButton(title: LetterKey.label(for: letter.text))
                key.frame = CGRect(x: 0, y: 0, width: width, height: height)
                key.overrideUserInterfaceStyle = .light
                key.fill = .clear
                key.layer.borderWidth = 0
                key.layer.shadowOpacity = 0
                key.updateSizing(scale: scale)
                key.setAlternativeHint(letter.alternatives[letter.defaultIndex])
                key.layoutIfNeeded()
                let labels = key.subviews.compactMap { $0 as? UILabel }
                XCTAssertEqual(labels.count, 2, description)
                let main = try ink(of: XCTUnwrap(labels.first), in: key)
                let hint = try ink(of: XCTUnwrap(labels.last), in: key)
                XCTAssertTrue(key.bounds.insetBy(dx: -0.5, dy: -0.5).contains(main), description)
                XCTAssertTrue(key.bounds.contains(hint), description)
                if main.intersects(hint) {
                    // Faint antialiasing fringes may meet without the visible
                    // characters overlapping. Use solid ink for that distinction.
                    let visibleMain = try ink(of: XCTUnwrap(labels.first), in: key, minimumAlpha: 32)
                    let visibleHint = try ink(of: XCTUnwrap(labels.last), in: key, minimumAlpha: 32)
                    XCTAssertFalse(visibleMain.intersects(visibleHint), description)
                }
                for (label, rendered) in zip(labels, [main, hint]) {
                    let line = CTLineCreateWithAttributedString(NSAttributedString(string: label.text ?? "",
                                                                                  attributes: [.font: label.font!]))
                    let fullInk = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
                    // Keep the clipping lower bound strict. Native backing-scale
                    // rasterization plus this 3× export can add a faint outer halo.
                    XCTAssertGreaterThanOrEqual(rendered.width, fullInk.width * label.transform.a - 1.1, description)
                    XCTAssertLessThanOrEqual(rendered.width, fullInk.width * label.transform.a + 2, description)
                    XCTAssertGreaterThanOrEqual(rendered.height, fullInk.height * label.transform.d - 1.1, description)
                    XCTAssertLessThanOrEqual(rendered.height, fullInk.height * label.transform.d + 2, description)
                }
            }
        }
    }

    func testShiftedBurmesePrimaryGlyphsFitCompactKeys() throws {
        let letters = KeyboardLayout.letters(.burmese, shift: false).flatMap { $0 }
            + KeyboardLayout.letters(.burmese, shift: true, numberRow: true).flatMap { $0 }
        let samples = letters.map { (LetterKey.label(for: $0.text), false) }
            + [("?၁၂၃", true), ("ကခ", true), ("abc", true), ("?123", true), ("÷×", true)]
        for (title, modifier) in samples {
            let key = KeyButton(title: title, modifier: modifier)
            key.frame = CGRect(x: 0, y: 0, width: 70, height: 24)
            key.fill = .clear
            key.layer.borderWidth = 0
            key.layer.shadowOpacity = 0
            key.layoutIfNeeded()
            let label = try XCTUnwrap(key.subviews.compactMap { $0 as? UILabel }.first)
            let rendered = try ink(of: label, in: key)
            XCTAssertTrue(key.bounds.insetBy(dx: -0.5, dy: -0.5).contains(rendered), title)
            let line = CTLineCreateWithAttributedString(NSAttributedString(string: label.text ?? "",
                                                                          attributes: [.font: label.font!]))
            let fullInk = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
            XCTAssertGreaterThanOrEqual(rendered.height, fullInk.height * label.transform.d - 1.1, title)
            XCTAssertLessThanOrEqual(rendered.height, fullInk.height * label.transform.d + 2, title)
        }
    }

    private func pixels(of key: KeyButton) throws -> Data {
        key.setNeedsLayout()
        key.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        let image = UIGraphicsImageRenderer(bounds: key.bounds, format: format).image { key.layer.render(in: $0.cgContext) }
        return try XCTUnwrap(image.cgImage?.dataProvider?.data) as Data
    }

    func testTurningHintsOffRestoresRenderingAndAlternateActions() throws {
        for style in [UIUserInterfaceStyle.light, .dark] {
            for (title, value) in [("က", "ဥ"), ("ဪ", "ဩ"), ("၂", "2"), ("e", "é"), ("။", ".")] {
                let key = KeyButton(title: title)
                key.frame = CGRect(x: 0, y: 0, width: 39, height: 43)
                key.overrideUserInterfaceStyle = style
                key.accessibilityCustomActions = [UIAccessibilityCustomAction(name: value) { _ in true }]
                let original = try pixels(of: key)
                for _ in 0..<3 {
                    key.setAlternativeHint(value)
                    key.updateSizing(scale: 1.3)
                    _ = try pixels(of: key)
                    key.updateSizing(scale: 1)
                    XCTAssertEqual(key.accessibilityValue, "Hold for " + value)
                    XCTAssertEqual(key.accessibilityCustomActions?.map(\.name), [value])
                    XCTAssertNil(key.currentTitle, "Keep hints compatible with the label-based Button Shapes fix.")
                    for label in key.subviews.compactMap({ $0 as? UILabel }) {
                        XCTAssertFalse(label.isAccessibilityElement)
                        XCTAssertFalse(label.isUserInteractionEnabled)
                    }
                    key.setAlternativeHint(nil)
                    XCTAssertEqual(try pixels(of: key), original, "\(title), style \(style.rawValue)")
                    XCTAssertNil(key.accessibilityValue)
                    XCTAssertEqual(key.accessibilityCustomActions?.map(\.name), [value])
                }
            }
        }
    }
}
#endif
