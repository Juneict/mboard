import UIKit

enum KeyColors {
    private static func adaptive(light: UIColor, dark: UIColor) -> UIColor {
        UIColor { traits in
            let color = traits.userInterfaceStyle == .dark ? dark : light
            return color.resolvedColor(with: traits)
        }
    }
    static let letter = adaptive(light: .white, dark: .systemGray3)
    static let alternateSurface = adaptive(light: UIColor(white: 0.90, alpha: 1),
                                           dark: UIColor(white: 0.39, alpha: 1))
    static let alternateSelection = adaptive(light: UIColor(red: 0.70, green: 0.82, blue: 0.95, alpha: 1),
                                             dark: UIColor(red: 0.22, green: 0.35, blue: 0.49, alpha: 1))
    static let modifier = adaptive(light: .systemGray4, dark: .systemGray5)
    static let languageSwitch = adaptive(light: UIColor(red: 0.75, green: 0.86, blue: 1, alpha: 1),
                                         dark: UIColor(red: 0.13, green: 0.29, blue: 0.45, alpha: 1))
    static let pressed = adaptive(light: .systemGray3, dark: .systemGray2)
    static let ink = UIColor.label
}

struct KeyboardPalette {
    let canvas, letter, modifier, accent, pressed, alternate, selection: UIColor

    static let system = Self(canvas: .clear, letter: KeyColors.letter, modifier: KeyColors.modifier,
                             accent: KeyColors.languageSwitch, pressed: KeyColors.pressed,
                             alternate: KeyColors.alternateSurface, selection: KeyColors.alternateSelection)

}

private extension KeyboardPalette {
    init(_ canvas: UInt32, _ letter: UInt32, _ modifier: UInt32, _ accent: UInt32) {
        func color(_ rgb: UInt32) -> UIColor {
            UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                    blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }
        self.init(canvas: color(canvas), letter: color(letter), modifier: color(modifier),
                  accent: color(accent), pressed: color(canvas), alternate: color(letter), selection: color(accent))
    }
}

extension KeyboardTheme {
    var style: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .dark, .dusk, .harbor: return .dark
        case .light, .jade, .rosewood: return .light
        }
    }

    var palette: KeyboardPalette {
        switch self {
        case .system: return .system
        case .light: return KeyboardPalette(0xDDDDE0, 0xFFFFFF, 0xC6C8CE, 0xBFD7F3)
        case .dark: return KeyboardPalette(0x242528, 0x494B50, 0x35363B, 0x344D68)
        case .jade: return KeyboardPalette(0xB9D0C5, 0xEFF7EF, 0xD2E3D5, 0x94C4AE)
        case .rosewood: return KeyboardPalette(0xD7BBB6, 0xFFF1E9, 0xEACFC7, 0xDEA99F)
        case .dusk: return KeyboardPalette(0x302C40, 0x504A63, 0x40394F, 0x655071)
        case .harbor: return KeyboardPalette(0x152B34, 0x304C59, 0x233D48, 0x32645F)
        }
    }

    func swatch(in traits: UITraitCollection) -> UIImage {
        let colors = palette
        let size = CGSize(width: 42, height: 28)
        return UIGraphicsImageRenderer(size: size).image { _ in
            func tile(_ color: UIColor, _ rect: CGRect, radius: CGFloat) {
                color.resolvedColor(with: traits).setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
            }
            let canvas = self == .system ? UIColor.systemGray3 : colors.canvas
            tile(canvas, CGRect(origin: .zero, size: size), radius: 6)
            for row in 0..<2 {
                for column in 0..<3 {
                    let color = row == 0 ? colors.letter : (column == 0 ? colors.accent : colors.modifier)
                    tile(color, CGRect(x: 4 + column * 12, y: 4 + row * 11, width: 10, height: 9), radius: 2)
                }
            }
        }.withRenderingMode(.alwaysOriginal)
    }
}
