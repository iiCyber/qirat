import Foundation

extension Locale {
    static let posix = Locale(identifier: "en_US_POSIX")
    /// عربي بأرقام غربية وتقويم ميلادي.
    static let qirat = Locale(identifier: "ar-SA-u-nu-latn-ca-gregory")
}

extension Decimal {
    /// تنسيق بأرقام 123 وفواصل آلاف.
    func amountText(minFraction: Int = 2, maxFraction: Int = 2, grouping: Bool = true) -> String {
        let formatter = NumberFormatter()
        formatter.locale = .posix
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = grouping
        formatter.groupingSeparator = ","
        formatter.groupingSize = 3
        formatter.minimumFractionDigits = minFraction
        formatter.maximumFractionDigits = maxFraction
        formatter.roundingMode = .halfUp
        return formatter.string(from: self as NSDecimalNumber) ?? "0"
    }

    /// الصيغة المنسوخة للحافظة: بلا فواصل آلاف حتى تُلصق في أي تطبيق كرقم.
    func plain(maxFraction: Int = 2) -> String {
        amountText(minFraction: 0, maxFraction: maxFraction, grouping: false)
    }
}
