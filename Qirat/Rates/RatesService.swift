import Foundation

/// أسعار مقابل الدولار: كم وحدة من كل عملة تساوي دولاراً واحداً.
struct RatesSnapshot: Codable, Equatable {
    enum Source: String, Codable {
        case coinbase, exchangeRateAPI

        var title: String {
            switch self {
            case .coinbase: "Coinbase"
            case .exchangeRateAPI: "ExchangeRate-API"
            }
        }
    }

    let source: Source
    let rates: [String: Decimal]
    /// وقت السعر: من المصدر إن ذكره، وإلا فوقت الجلب.
    let date: Date

    func rate(from: String, to: String) -> Decimal? {
        if from == to { return 1 }
        guard let source = rates[from], let target = rates[to], source > 0 else { return nil }
        return target / source
    }
}

protocol RatesProviding: Sendable {
    func fetch() async throws -> RatesSnapshot
}

/// المصدر الأساسي Coinbase، والاحتياطي ExchangeRate-API (تحديث يومي). كلاهما مجاني وبلا مفتاح.
struct RatesService: RatesProviding {
    enum Failure: Error { case badResponse }

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    func fetch() async throws -> RatesSnapshot {
        do {
            return try Self.decodeCoinbase(await load("https://api.coinbase.com/v2/exchange-rates?currency=USD"), now: .now)
        } catch {
            try Task.checkCancellation()
            return try Self.decodeExchangeRateAPI(await load("https://open.er-api.com/v6/latest/USD"))
        }
    }

    private func load(_ address: String) async throws -> Data {
        guard let url = URL(string: address) else { throw Failure.badResponse }
        let (data, response) = try await Self.session.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure.badResponse }
        return data
    }

    static func decodeCoinbase(_ data: Data, now: Date) throws -> RatesSnapshot {
        struct Response: Decodable {
            struct Payload: Decodable { let rates: [String: String] }
            let data: Payload
        }
        let raw = try JSONDecoder().decode(Response.self, from: data).data.rates
        return try snapshot(.coinbase, raw.compactMapValues { Decimal(string: $0, locale: .posix) }, date: now)
    }

    static func decodeExchangeRateAPI(_ data: Data) throws -> RatesSnapshot {
        struct Response: Decodable {
            let rates: [String: Decimal]
            let time_last_update_unix: TimeInterval
        }
        let response = try JSONDecoder().decode(Response.self, from: data)
        return try snapshot(.exchangeRateAPI, response.rates, date: Date(timeIntervalSince1970: response.time_last_update_unix))
    }

    /// أسعار الربط الرسمية بالدولار. سعر السوق الذي يعيده المصدر يحيد عنها بأجزاء من المئة.
    private static let pegs: [String: Decimal] = [
        "SAR": Decimal(string: "3.75")!, "AED": Decimal(string: "3.6725")!, "QAR": Decimal(string: "3.64")!,
        "BHD": Decimal(string: "0.376")!, "OMR": Decimal(string: "0.3845")!,
    ]

    /// يعتمد السعر الرسمي ما دام سعر السوق ضمن 1% منه، وإلا فسعر السوق.
    static func applyingPegs(to rates: [String: Decimal]) -> [String: Decimal] {
        rates.merging(pegs) { market, official in
            abs(market - official) / official <= Decimal(string: "0.01")! ? official : market
        }
        .filter { rates[$0.key] != nil }
    }

    /// يبقي العملات المعروفة فقط (Coinbase يعيد العملات الرقمية أيضاً) ويرفض رداً بلا الريال.
    private static func snapshot(_ source: RatesSnapshot.Source, _ rates: [String: Decimal], date: Date) throws -> RatesSnapshot {
        let known = Set(CurrencyCatalog.all.map(\.code))
        var valid = rates.filter { known.contains($0.key) && $0.value > 0 }
        valid["USD"] = 1
        guard valid["SAR"] != nil, valid.count > 20 else { throw Failure.badResponse }
        return RatesSnapshot(source: source, rates: applyingPegs(to: valid), date: date)
    }
}
