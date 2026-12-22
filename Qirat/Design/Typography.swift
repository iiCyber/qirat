import SwiftUI
import UIKit

extension Font {
    enum ArabicWeight: String {
        case regular = "thmanyahsans-Regular"
        case medium = "thmanyahsans-Medium"
        case bold = "thmanyahsans-Bold"

        var system: UIFont.Weight {
            switch self {
            case .regular: .regular
            case .medium: .medium
            case .bold: .bold
            }
        }
    }

    /// خط ثمانية للنصوص، ويحل خط النظام محله إن لم يكن الخط مضمّناً في النسخة.
    static func arabic(_ size: CGFloat, _ weight: ArabicWeight = .regular) -> Font {
        Font(UIFont.arabic(size, weight))
    }

    /// أرقام ثابتة العرض. أرقام ثمانية متفاوتة العرض ولا تدعم التثبيت، لذلك نستخدم SF Pro للمبالغ.
    static func amount(_ size: CGFloat, _ weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight).monospacedDigit()
    }
}

extension UIFont {
    static func arabic(_ size: CGFloat, _ weight: Font.ArabicWeight) -> UIFont {
        UIFont(name: weight.rawValue, size: size) ?? .systemFont(ofSize: size, weight: weight.system)
    }
}

enum TabBarStyle {
    static func apply() {
        let attributes: [NSAttributedString.Key: Any] = [.font: UIFont.arabic(11, .medium)]
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .normal)
        UITabBarItem.appearance().setTitleTextAttributes(attributes, for: .selected)
    }
}
