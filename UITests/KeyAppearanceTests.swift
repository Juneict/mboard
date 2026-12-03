import UIKit
import XCTest

#if targetEnvironment(simulator)
@MainActor
final class KeyAppearanceTests: XCTestCase {
    // These private functions are confined to simulator tests. Shipping targets
    // use only the public UIAccessibility APIs to read the user's preference.
    private func withButtonShapes(_ body: (_ setEnabled: (Bool) -> Void) throws -> Void) throws {
        let library = try XCTUnwrap(dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW))
        defer { dlclose(library) }
        let symbol = try XCTUnwrap(dlsym(library, "_AXSSetButtonShapesEnabled"))
        let setEnabled = unsafeBitCast(symbol, to: (@convention(c) (Int32) -> Void).self)
        let keySymbol = try XCTUnwrap(dlsym(library, "kAXSButtonShapesEnabledPreference"))
        let key = keySymbol.assumingMemoryBound(to: CFString.self).pointee
        let domain = "com.apple.Accessibility" as CFString
        let previousValue = CFPreferencesCopyAppValue(key, domain)
        let originallyEnabled = UIAccessibility.buttonShapesEnabled
        defer {
            setEnabled(originallyEnabled ? 1 : 0)
            CFPreferencesSetAppValue(key, previousValue, domain)
            CFPreferencesAppSynchronize(domain)
            NotificationCenter.default.post(name: UIAccessibility.buttonShapesEnabledStatusDidChangeNotification, object: nil)
        }
        try body { enabled in
            setEnabled(enabled ? 1 : 0)
            XCTAssertEqual(UIAccessibility.buttonShapesEnabled, enabled)
            NotificationCenter.default.post(name: UIAccessibility.buttonShapesEnabledStatusDidChangeNotification, object: nil)
        }
    }

    private func pixels(of key: KeyButton) throws -> Data {
        key.setNeedsLayout()
        key.layoutIfNeeded()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(bounds: key.bounds, format: format).image { context in
            key.layer.render(in: context.cgContext)
        }
        return try XCTUnwrap(image.cgImage?.dataProvider?.data) as Data
    }

    func testButtonShapesPreserveKeycapRendering() throws {
        try withButtonShapes { setEnabled in
            for style in [UIUserInterfaceStyle.light, .dark] {
                for title in ["a", "A", "က", "◌ိ", "၁", "၂", "၆", "ကခ", "abc", "123", "?123", "?၁၂၃", "English", "÷×", "≤", "≥", "≠", "±", "…", "—"] {
                    let key = KeyButton(title: title)
                    key.frame = CGRect(x: 0, y: 0, width: 64, height: 60)
                    key.overrideUserInterfaceStyle = style
                    setEnabled(false)
                    let ordinary = try pixels(of: key)
                    setEnabled(true)
                    XCTAssertEqual(try pixels(of: key), ordinary, "Changed key: \(title), style: \(style.rawValue)")
                    XCTAssertNil(key.currentTitle, "Key text must stay outside UIKit's decorated button title.")
                    XCTAssertEqual(key.layer.borderWidth, 0)
                    XCTAssertTrue(key.isAccessibilityElement)
                    XCTAssertEqual(key.accessibilityLabel, title)
                    for label in key.subviews.compactMap({ $0 as? UILabel }) {
                        XCTAssertFalse(label.isAccessibilityElement)
                        XCTAssertFalse(label.isUserInteractionEnabled)
                    }
                }
            }
        }
    }

    func testTransparentCommandsKeepAnAccessibleShape() throws {
        try withButtonShapes { setEnabled in
            setEnabled(false)
            let key = KeyButton(title: "Done", modifier: true)
            key.surface = .transparent
            XCTAssertEqual(key.layer.borderWidth, 0)
            setEnabled(true)
            XCTAssertEqual(key.layer.borderWidth, 1)
            for style in [UIUserInterfaceStyle.light, .dark] {
                key.overrideUserInterfaceStyle = style
                key.traitCollectionDidChange(nil)
                XCTAssertEqual(key.layer.borderColor, KeyColors.ink.resolvedColor(with: key.traitCollection).cgColor)
            }
            key.isHighlighted = true
            XCTAssertEqual(key.layer.borderWidth, 1)
            key.surface = .letter
            XCTAssertEqual(key.layer.borderWidth, 0)
            key.surface = .transparent
            XCTAssertEqual(key.layer.borderWidth, 1)
            setEnabled(false)
            XCTAssertEqual(key.layer.borderWidth, 0)
        }
    }

    func testTitleUpdatesPreserveSizingAndDisabledAccessibility() {
        let key = KeyButton(title: "a")
        key.updateSizing(scale: 1.3)
        key.isEnabled = false
        key.setKeyTitle("၂")
        XCTAssertEqual(key.keyTitle, "၂")
        XCTAssertEqual(key.accessibilityLabel, "၂")
        XCTAssertTrue(key.accessibilityTraits.contains(.button))
        XCTAssertTrue(key.accessibilityTraits.contains(.notEnabled))
        let label = key.subviews.compactMap { $0 as? UILabel }.first
        XCTAssertEqual(label?.font.pointSize, 31)
        key.setKeyTitle("A")
        XCTAssertEqual(label?.font.pointSize ?? 0, 23 * 1.3, accuracy: 0.01)
        key.updateSizing(scale: 1)
        XCTAssertEqual(label?.font.pointSize, 23)
        key.setKeyTitle("က")
        XCTAssertEqual(label?.font.pointSize, 24)
        key.isEnabled = true
        XCTAssertFalse(key.accessibilityTraits.contains(.notEnabled))
        XCTAssertTrue(key.accessibilityTraits.contains(.button))
    }
}
#endif
