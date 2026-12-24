import CoreText
import SwiftUI
import UIKit

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }

    init(light: Color, dark: Color) {
        self.init(UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

public enum FirstWordColors {
    // Fixed brand tokens
    public static let warmIvory = Color(hex: 0xF6F2E8)
    public static let creamPaper = Color(hex: 0xFFFDF8)
    public static let deepForestGreen = Color(hex: 0x15392D)
    public static let deepForestDark = Color(hex: 0x0C231B)
    public static let forestGreenLight = Color(hex: 0x285847)
    public static let mutedGold = Color(hex: 0xB8954F)
    public static let softGoldBright = Color(hex: 0xD7BA7A)
    public static let completedGreen = Color(hex: 0x1D5D46)
    public static let inProgressGold = Color(hex: 0xB8954F)
    public static let errorCrimson = Color(hex: 0x9E3B33)

    // Adaptive editorial tokens
    public static let background = Color(light: Color(hex: 0xF6F2E8), dark: Color(hex: 0x0E1210))
    public static let surface = Color(light: Color(hex: 0xFFFDF8), dark: Color(hex: 0x161C19))
    public static let surfaceElevated = Color(light: Color(hex: 0xF1E9D6), dark: Color(hex: 0x202824))
    public static let primary = Color(light: Color(hex: 0x15392D), dark: Color(hex: 0x93BDA7))
    public static let secondary = Color(light: Color(hex: 0xB8954F), dark: Color(hex: 0xD4B776))
    public static let textPrimary = Color(light: Color(hex: 0x21211F), dark: Color(hex: 0xF0ECE2))
    public static let textSecondary = Color(light: Color(hex: 0x605C53), dark: Color(hex: 0xACA79B))
    public static let outline = Color(light: Color(hex: 0xE2DBC8), dark: Color(hex: 0x2D3631))
    public static let primaryContainer = Color(light: Color(hex: 0xE4ECE7), dark: Color(hex: 0x1D332B))

    // Paired NT & OT Badges
    public static let ntBg = Color(light: Color(hex: 0xE6EFEA), dark: Color(hex: 0x1E332A))
    public static let ntFg = Color(light: Color(hex: 0x15392D), dark: Color(hex: 0x9AC5AE))
    public static let otBg = Color(light: Color(hex: 0xF5ECD8), dark: Color(hex: 0x312A1C))
    public static let otFg = Color(light: Color(hex: 0x836221), dark: Color(hex: 0xE0C381))

    // 4 Highlight Colors (Light/Dark aware)
    public static func highlightColor(name: String, isDark: Bool) -> Color {
        switch name.lowercased() {
        case "sage":
            return isDark ? Color(hex: 0x244435) : Color(hex: 0xD2E5D8)
        case "sky":
            return isDark ? Color(hex: 0x253C4B) : Color(hex: 0xD6E4EE)
        case "rose":
            return isDark ? Color(hex: 0x4D2B2A) : Color(hex: 0xF0D7D5)
        default:
            return isDark ? Color(hex: 0x56471E) : Color(hex: 0xF3E2A6)
        }
    }
}

public enum FirstWordFont {
    public static func serif(_ size: CGFloat, weight: Font.Weight = .regular, italic: Bool = false) -> Font {
        let name = italic ? "Lora-Italic" : "Lora"
        return Font.custom(name, size: size).weight(weight)
    }

    public static func sans(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Font.custom("Plus Jakarta Sans", size: size).weight(weight)
    }
}

public extension UIFont {
    static func firstWordLora(size: CGFloat, weightValue: CGFloat = 400) -> UIFont {
        let base = UIFontDescriptor(name: "Lora-Regular", size: size)
        let varied = base.addingAttributes([
            kCTFontVariationAttribute as UIFontDescriptor.AttributeName: [0x77676874: weightValue]
        ])
        return UIFont(descriptor: varied, size: size)
    }

    static func firstWordJakarta(size: CGFloat, weightValue: CGFloat = 400) -> UIFont {
        let base = UIFontDescriptor(name: "PlusJakartaSans-Regular", size: size)
        let varied = base.addingAttributes([
            kCTFontVariationAttribute as UIFontDescriptor.AttributeName: [0x77676874: weightValue]
        ])
        return UIFont(descriptor: varied, size: size)
    }
}
