import Foundation
import Observation

@MainActor
@Observable
final class RatesStore {
    private(set) var snapshot: RatesSnapshot?
    private(set) var isRefreshing = false
    private(set) var lastRefreshFailed = false

    @ObservationIgnored private let service: any RatesProviding
    @ObservationIgnored private let cacheURL: URL

    init(service: any RatesProviding = RatesService(), cacheURL: URL? = nil) {
        self.service = service
        self.cacheURL = cacheURL ?? URL.applicationSupportDirectory.appending(path: "rates.json")
        if let data = try? Data(contentsOf: self.cacheURL) {
            snapshot = try? JSONDecoder().decode(RatesSnapshot.self, from: data)
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }
        do {
            let fresh = try await service.fetch()
            snapshot = fresh
            lastRefreshFailed = false
            save(fresh)
        } catch {
            if !Task.isCancelled { lastRefreshFailed = true }
        }
    }

    /// يحدّث فوراً ثم كل دقيقة إلى أن تُلغى المهمة.
    func keepFresh() async {
        while !Task.isCancelled {
            await refresh()
            try? await Task.sleep(for: .seconds(60))
        }
    }

    private func save(_ snapshot: RatesSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: cacheURL, options: .atomic)
    }
}

#if DEBUG
/// أسعار ثابتة للقطات الشاشة الآلية فقط.
struct SampleRates: RatesProviding {
    func fetch() async throws -> RatesSnapshot {
        RatesSnapshot(source: .coinbase, rates: [
            "USD": 1, "SAR": 3.75, "EUR": 0.86, "GBP": 0.75, "AED": 3.6725, "KWD": 0.307, "QAR": 3.64,
            "BHD": 0.377, "OMR": 0.3845, "EGP": 47.5, "TRY": 42.8, "INR": 90.1, "JPY": 156, "CNY": 7.04,
            "CHF": 0.79, "JOD": 0.709,
        ], date: .now)
    }
}
#endif
