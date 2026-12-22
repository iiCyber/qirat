import XCTest
@testable import Qirat

final class RatesTests: XCTestCase {
    private struct Stub: RatesProviding {
        var result: RatesSnapshot?
        func fetch() async throws -> RatesSnapshot {
            guard let result else { throw URLError(.notConnectedToInternet) }
            return result
        }
    }

    private let sample = RatesSnapshot(
        source: .coinbase, rates: ["USD": 1, "SAR": 3.75, "EUR": 0.8], date: Date(timeIntervalSince1970: 1_800_000_000)
    )

    func testCrossRates() {
        XCTAssertEqual(sample.rate(from: "USD", to: "SAR"), Decimal(string: "3.75"))
        XCTAssertEqual(sample.rate(from: "SAR", to: "SAR"), 1)
        XCTAssertEqual(sample.rate(from: "EUR", to: "SAR")?.rounded(4), Decimal(string: "4.6875"))
        XCTAssertNil(sample.rate(from: "SAR", to: "XXX"))
    }

    func testDecodingCoinbaseKeepsOnlyKnownCurrencies() throws {
        let known = CurrencyCatalog.all.prefix(30).map { "\"\($0.code)\":\"2.5\"" }.joined(separator: ",")
        let json = "{\"data\":{\"currency\":\"USD\",\"rates\":{\(known),\"BTC\":\"0.00001\"}}}"
        let snapshot = try RatesService.decodeCoinbase(Data(json.utf8), now: .now)
        XCTAssertNil(snapshot.rates["BTC"])
        XCTAssertEqual(snapshot.rates["SAR"], Decimal(string: "2.5"))
        XCTAssertEqual(snapshot.rates["USD"], 1)
    }

    func testPeggedCurrenciesUseTheOfficialRateUnlessTheMarketMovesAway() {
        let rates = RatesService.applyingPegs(to: ["SAR": Decimal(string: "3.7586785")!, "QAR": 4, "EUR": 0.9])
        XCTAssertEqual(rates["SAR"], Decimal(string: "3.75"))
        XCTAssertEqual(rates["QAR"], 4)
        XCTAssertEqual(rates.count, 3)
    }

    func testDecodingRejectsResponseWithoutRiyal() {
        let json = "{\"data\":{\"currency\":\"USD\",\"rates\":{\"EUR\":\"0.8\"}}}"
        XCTAssertThrowsError(try RatesService.decodeCoinbase(Data(json.utf8), now: .now))
    }

    @MainActor
    func testLastRatesSurviveOfflineLaunch() async {
        let cache = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: cache) }
        await RatesStore(service: Stub(result: sample), cacheURL: cache).refresh()

        let offline = RatesStore(service: Stub(result: nil), cacheURL: cache)
        XCTAssertEqual(offline.snapshot, sample)
        await offline.refresh()
        XCTAssertTrue(offline.lastRefreshFailed)
        XCTAssertEqual(offline.snapshot, sample)
    }

    func testCurrencySearch() {
        func codes(_ query: String) -> [String] { CurrencyCatalog.search(query).map(\.code) }
        XCTAssertTrue(codes("امارات").contains("AED"))
        XCTAssertTrue(codes("kwd").contains("KWD"))
        XCTAssertTrue(codes("€").contains("EUR"))
        XCTAssertTrue(codes("🇯🇵").contains("JPY"))
        XCTAssertTrue(codes("زززز").isEmpty)
    }

    func testCatalogHasNoDuplicates() {
        XCTAssertEqual(Set(CurrencyCatalog.all.map(\.code)).count, CurrencyCatalog.all.count)
    }
}
