import Foundation

struct Currency: Identifiable, Hashable {
    let code: String
    let name: String
    let flag: String
    let symbol: String
    let keywords: String

    var id: String { code }

    var fractionDigits: Int {
        switch code {
        case "KWD", "BHD", "OMR", "JOD", "IQD", "TND", "LYD": 3
        default: 2
        }
    }
}

enum CurrencyCatalog {
    static let gulf = ["SAR", "AED", "KWD", "QAR", "BHD", "OMR"]
    static let popular = ["USD", "EUR", "GBP", "EGP", "TRY", "INR", "JPY", "CNY", "CHF", "JOD"]

    static let all: [Currency] = codes.map(make)
    private static let index = Dictionary(uniqueKeysWithValues: all.map { ($0.code, $0) })

    static func currency(_ code: String) -> Currency { index[code] ?? make(code) }

    static func search(_ query: String) -> [Currency] {
        let term = normalize(query)
        guard !term.isEmpty else { return all }
        return all.filter { currency in
            normalize([currency.code, currency.name, currency.symbol, currency.keywords].joined(separator: " "))
                .contains(term) || query.contains(currency.flag)
        }
    }

    /// يوحّد الهمزات والتاء المربوطة والياء حتى لا تعيق الإملاء البحث.
    static func normalize(_ text: String) -> String {
        var result = text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .posix)
        for (from, to) in [("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ة", "ه"), ("ى", "ي"), ("ـ", "")] {
            result = result.replacingOccurrences(of: from, with: to)
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let codes = gulf + popular + [
        "ALL", "AMD", "ANG", "AOA", "ARS", "AUD", "AWG", "AZN", "BAM", "BBD", "BDT", "BIF", "BMD", "BND", "BOB",
        "BRL", "BSD", "BTN", "BWP", "BYN", "BZD", "CAD", "CDF", "CLP", "COP", "CRC", "CVE", "CZK", "DJF", "DKK",
        "DOP", "DZD", "ETB", "FJD", "GEL", "GHS", "GMD", "GNF", "GTQ", "GYD", "HKD", "HNL", "HUF", "IDR", "IQD",
        "ISK", "JMD", "KES", "KGS", "KHR", "KMF", "KRW", "KYD", "KZT", "LAK", "LBP", "LKR", "LRD", "LSL", "LYD",
        "MAD", "MDL", "MGA", "MKD", "MMK", "MNT", "MOP", "MRU", "MUR", "MVR", "MWK", "MXN", "MYR", "MZN", "NAD",
        "NGN", "NIO", "NOK", "NPR", "NZD", "PAB", "PEN", "PGK", "PHP", "PKR", "PLN", "PYG", "RON", "RSD", "RWF",
        "SBD", "SCR", "SDG", "SEK", "SGD", "SOS", "SRD", "SYP", "SZL", "THB", "TJS", "TMT", "TND", "TOP", "TTD",
        "TWD", "TZS", "UAH", "UGX", "UYU", "UZS", "VND", "VUV", "WST", "XAF", "XCD", "XOF", "XPF", "YER", "ZAR", "ZMW",
    ]

    private static let details: [String: (symbol: String, keywords: String)] = [
        "SAR": ("⃁", "السعودية ريال ر.س saudi riyal"),
        "AED": ("د.إ", "الإمارات دبي أبوظبي emirates dirham dubai"),
        "KWD": ("د.ك", "الكويت kuwait dinar"),
        "QAR": ("ر.ق", "قطر qatar riyal"),
        "BHD": ("د.ب", "البحرين bahrain dinar"),
        "OMR": ("ر.ع", "عمان مسقط oman rial"),
        "USD": ("$", "أمريكا الولايات المتحدة us dollar"),
        "EUR": ("€", "أوروبا ألمانيا فرنسا إيطاليا إسبانيا euro europe"),
        "GBP": ("£", "بريطانيا إنجلترا لندن british pound sterling"),
        "EGP": ("ج.م", "مصر egypt pound"),
        "TRY": ("₺", "تركيا turkey lira"),
        "INR": ("₹", "الهند india rupee"),
        "JPY": ("¥", "اليابان japan yen"),
        "CNY": ("¥", "الصين china yuan"),
        "CHF": ("Fr", "سويسرا swiss franc"),
        "JOD": ("د.أ", "الأردن jordan dinar"),
        "KRW": ("₩", "كوريا korea won"),
        "PKR": ("₨", "باكستان pakistan rupee"),
        "PHP": ("₱", "الفلبين philippines peso"),
        "IDR": ("Rp", "إندونيسيا indonesia rupiah"),
        "MYR": ("RM", "ماليزيا malaysia ringgit"),
        "THB": ("฿", "تايلاند thailand baht"),
        "BDT": ("৳", "بنغلاديش bangladesh taka"),
        "CAD": ("$", "كندا canada dollar"),
        "AUD": ("$", "أستراليا australia dollar"),
    ]

    private static func make(_ code: String) -> Currency {
        let english = Locale.posix.localizedString(forCurrencyCode: code)
            ?? Locale(identifier: "en").localizedString(forCurrencyCode: code) ?? ""
        let detail = details[code]
        return Currency(
            code: code,
            name: Locale.qirat.localizedString(forCurrencyCode: code) ?? code,
            flag: flag(for: code),
            symbol: detail?.symbol ?? "",
            keywords: "\(english) \(detail?.keywords ?? "")"
        )
    }

    private static func flag(for code: String) -> String {
        switch code {
        case "EUR": return "🇪🇺"
        case "ANG": return "🇨🇼"
        case "XAF": return "🇨🇲"
        case "XOF": return "🇸🇳"
        case "XCD": return "🇦🇬"
        case "XPF": return "🇵🇫"
        default:
            // أول حرفين من رمز ISO 4217 هما رمز الدولة.
            return String(String.UnicodeScalarView(code.prefix(2).unicodeScalars.compactMap {
                UnicodeScalar(0x1F1E6 + $0.value - 65)
            }))
        }
    }
}
