import SwiftUI
import UIKit

enum Theme: String, CaseIterable, Identifiable {
    case system, light, dark

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var title: String {
        switch self {
        case .system: "حسب النظام"
        case .light: "نهاري"
        case .dark: "ليلي"
        }
    }

    var icon: String {
        switch self {
        case .system: "circle.lefthalf.filled"
        case .light: "sun.max"
        case .dark: "moon"
        }
    }
}

/// ألوان التطبيق: أخضر داكن وذهبي هادئ، بقيمة لكل وضع.
enum Palette {
    static let background = dynamic(light: 0xF5F3EB, dark: 0x06130E)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x0D211A)
    static let surfaceRaised = dynamic(light: 0xFBFAF5, dark: 0x132C23)
    static let hairline = dynamic(light: 0xE2DDCD, dark: 0x21402F)
    static let text = dynamic(light: 0x0E2A20, dark: 0xF3EFE4)
    static let textSecondary = dynamic(light: 0x5B6B63, dark: 0x9DB0A6)
    /// ذهبي للنصوص والأيقونات: أغمق نهاراً ليبقى مقروءاً على الخلفية العاجية.
    static let gold = dynamic(light: 0x84621F, dark: 0xDCC48C)
    static let selection = dynamic(light: 0x0F3B2D, dark: 0xDCC48C)
    static let onSelection = dynamic(light: 0xF3E6C4, dark: 0x0A1F17)

    // البطاقة الرئيسية وشاشة الفتح لا تتغيران بين الوضعين.
    static let cardTop = Color(hex: 0x17503D)
    static let cardMiddle = Color(hex: 0x0D3527)
    static let cardBottom = Color(hex: 0x071F17)
    static let cardText = Color(hex: 0xF7F2E4)
    static let cardSecondary = Color(hex: 0xAFC4B9)
    static let cardGold = Color(hex: 0xE4CE99)
    static let splash = Color(hex: 0x08241B)

    static let metal = LinearGradient(
        colors: [Color(hex: 0xF0DFB2), Color(hex: 0xB08D4A), Color(hex: 0xE4CE99), Color(hex: 0x8C6C31)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

extension Color {
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }
}
