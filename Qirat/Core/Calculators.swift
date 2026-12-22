import Foundation

extension Decimal {
    /// تقريب تجاري: النصف يُقرَّب بعيداً عن الصفر.
    func rounded(_ scale: Int = 2) -> Decimal {
        var source = self
        var result = Decimal()
        NSDecimalRound(&result, &source, scale, .plain)
        return result
    }
}

struct VATResult: Equatable {
    static let rate = Decimal(15) / 100

    let base: Decimal
    let tax: Decimal
    let total: Decimal

    /// المبلغ غير شامل الضريبة.
    static func adding(to amount: Decimal) -> VATResult {
        let base = amount.rounded()
        let tax = (base * rate).rounded()
        return VATResult(base: base, tax: tax, total: base + tax)
    }

    /// المبلغ شامل الضريبة. تُحسب الضريبة بالطرح حتى يطابق المجموع المبلغ المدخل تماماً.
    static func extracting(from amount: Decimal) -> VATResult {
        let total = amount.rounded()
        let base = (total / (1 + rate)).rounded()
        return VATResult(base: base, tax: total - base, total: total)
    }
}

struct DiscountResult: Equatable {
    let original: Decimal
    let savings: Decimal
    let final: Decimal

    init(price: Decimal, percent: Decimal) {
        original = price.rounded()
        savings = (original * min(max(percent, 0), 100) / 100).rounded()
        final = original - savings
    }
}

enum Percentage {
    /// كم يساوي ‎x%‎ من y.
    static func portion(_ x: Decimal, of y: Decimal) -> Decimal {
        (x * y / 100).rounded(4)
    }

    /// ما نسبة x من y. لا قيمة لها عندما يكون y صفراً.
    static func ratio(_ x: Decimal, of y: Decimal) -> Decimal? {
        y == 0 ? nil : (x / y * 100).rounded(4)
    }
}
