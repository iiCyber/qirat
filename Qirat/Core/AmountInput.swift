import Foundation

/// نص رقمي يُكتب من لوحة الأرقام، مع حدود للطول ومنع الصيغ غير الصالحة.
struct AmountInput: Equatable {
    private(set) var raw = ""
    var maxIntegerDigits = 12
    var maxFractionDigits = 2

    init(maxIntegerDigits: Int = 12, maxFractionDigits: Int = 2) {
        self.maxIntegerDigits = maxIntegerDigits
        self.maxFractionDigits = maxFractionDigits
    }

    var isEmpty: Bool { raw.isEmpty }
    var value: Decimal { Decimal(string: raw, locale: .posix) ?? 0 }

    /// الرقم كما يظهر أثناء الكتابة، بفواصل الآلاف ومع إبقاء الفاصلة العشرية المكتوبة.
    var display: String {
        guard !raw.isEmpty else { return "0" }
        let parts = raw.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        let grouped = Self.grouped(parts[0])
        return parts.count > 1 ? "\(grouped).\(parts[1])" : grouped
    }

    /// تعيد `false` إذا رُفض الإدخال.
    @discardableResult
    mutating func append(digit: Int) -> Bool {
        guard (0...9).contains(digit) else { return false }
        if let dot = raw.firstIndex(of: ".") {
            guard raw.distance(from: dot, to: raw.endIndex) - 1 < maxFractionDigits else { return false }
        } else {
            if raw == "0" { raw = "" }
            guard raw.count < maxIntegerDigits else { return false }
        }
        raw.append(String(digit))
        return true
    }

    @discardableResult
    mutating func appendSeparator() -> Bool {
        guard maxFractionDigits > 0, !raw.contains(".") else { return false }
        raw += raw.isEmpty ? "0." : "."
        return true
    }

    mutating func deleteLast() {
        guard !raw.isEmpty else { return }
        raw.removeLast()
        if raw == "0" { raw = "" }
    }

    mutating func clear() { raw = "" }

    /// يقبل نصاً ملصوقاً بأرقام عربية أو غربية وبفواصل آلاف.
    @discardableResult
    mutating func replace(with text: String) -> Bool {
        var candidate = AmountInput(maxIntegerDigits: maxIntegerDigits, maxFractionDigits: maxFractionDigits)
        var hasDigit = false
        for character in Self.numericPart(of: text) {
            if let digit = character.wholeNumberValue, (0...9).contains(digit) {
                hasDigit = true
                if !candidate.append(digit: digit), !candidate.raw.contains(".") { return false }
            } else if character == "." || character == "٫" {
                guard candidate.appendSeparator() else { return false }
            } else if character == "-" || character == "−" {
                return false
            }
        }
        guard hasDigit else { return false }
        self = candidate
        return true
    }

    /// يبدأ من أول رقم وينتهي عند آخر رقم، فتُتجاهل النقاط داخل اختصار مثل «ر.س».
    private static func numericPart(of text: String) -> Substring {
        guard let first = text.firstIndex(where: { $0.isWholeNumber }),
              let last = text.lastIndex(where: { $0.isWholeNumber }) else { return "" }
        let hasSign = first > text.startIndex && "-−".contains(text[text.index(before: first)])
        return text[(hasSign ? text.index(before: first) : first)...last]
    }

    private static func grouped(_ digits: Substring) -> String {
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { result.append(",") }
            result.append(digit)
        }
        return result
    }
}
