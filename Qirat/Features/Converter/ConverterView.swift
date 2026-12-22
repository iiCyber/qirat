import SwiftUI

struct ConverterView: View {
    private enum Side: String, Identifiable {
        case from, to
        var id: String { rawValue }
    }

    @AppStorage("fromCurrency") private var from = "SAR"
    @AppStorage("toCurrency") private var to = "USD"
    @State private var amount: AmountInput = {
        var input = AmountInput()
        input.replace(with: "100")
        return input
    }()
    @State private var store = ConverterView.makeStore()
    @State private var picking: Side?
    @State private var swaps = 0.0

    @Environment(\.scenePhase) private var scenePhase

    private var rate: Decimal? { store.snapshot?.rate(from: from, to: to) }
    private var converted: Decimal? { rate.map { amount.value * $0 } }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                PageHeader(title: "العملات")
                converterCard
                rateCard
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .refreshable { await store.refresh() }
        .safeAreaInset(edge: .bottom, spacing: 0) { Keypad(input: $amount) }
        .background(Palette.background.ignoresSafeArea())
        .task(id: scenePhase) {
            if scenePhase == .active { await store.keepFresh() }
        }
        .sheet(item: $picking) { side in
            CurrencyPicker(selected: side == .from ? from : to, available: store.snapshot?.rates.keys.map { $0 }) {
                select($0, for: side)
            }
        }
        .onAppear { if LaunchOptions.demo == .picker { picking = .to } }
    }

    private var converterCard: some View {
        VStack(spacing: 0) {
            row(.from, code: from, text: amount.display)
                .amountEditingMenu(input: $amount)
            ZStack {
                Rectangle().fill(Palette.cardGold.opacity(0.18)).frame(height: 1)
                Button(action: swap) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Palette.cardBottom)
                        .rotationEffect(.degrees(swaps * 180))
                        .frame(width: 46, height: 46)
                        .background(Palette.metal, in: .circle)
                        .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("عكس العملتين")
            }
            row(.to, code: to, text: converted.map { format($0, code: to) } ?? "—")
        }
        .padding(.vertical, 10)
        .bankCard()
    }

    private func row(_ side: Side, code: String, text: String) -> some View {
        let currency = CurrencyCatalog.currency(code)
        return HStack(spacing: 10) {
            Button {
                Haptics.selection()
                picking = side
            } label: {
                HStack(spacing: 10) {
                    Text(currency.flag).font(.system(size: 32))
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(code).font(.system(size: 17, weight: .semibold))
                            Image(systemName: "chevron.down").font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Palette.cardGold)
                        }
                        Text(currency.name)
                            .font(.arabic(12))
                            .foregroundStyle(Palette.cardSecondary)
                            .lineLimit(1)
                    }
                }
                .foregroundStyle(Palette.cardText)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(side == .from ? "من" : "إلى") \(currency.name)")
            .accessibilityHint("يفتح قائمة العملات")

            Spacer(minLength: 8)

            HStack(spacing: 5) {
                MoneyText(
                    text: text,
                    size: 32,
                    weight: .semibold,
                    unit: code == "SAR" ? .riyal : .none,
                    symbolColor: Palette.cardGold
                )
                .foregroundStyle(side == .from ? Palette.cardText : Palette.cardGold)
                if side == .from { Caret() }
            }
            .environment(\.layoutDirection, .leftToRight)

            if side == .to, let converted {
                CopyButton(value: converted.plain(maxFraction: fraction(converted, code: to)), label: "الناتج")
                    .padding(.trailing, -10)
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 84)
    }

    private var rateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let rate {
                HStack {
                    Text("سعر الصرف")
                        .font(.arabic(15, .medium))
                        .foregroundStyle(Palette.textSecondary)
                    Spacer()
                    HStack(spacing: 7) {
                        unitText("1", code: from)
                        Text(verbatim: "=").font(.amount(16)).foregroundStyle(Palette.gold)
                        unitText(rate.amountText(minFraction: 2, maxFraction: rate < 1 ? 6 : 4), code: to)
                    }
                    .environment(\.layoutDirection, .leftToRight)
                    .foregroundStyle(Palette.text)
                }
                Rectangle().fill(Palette.hairline).frame(height: 1)
            }
            HStack(spacing: 8) {
                Circle()
                    .fill(store.lastRefreshFailed ? Color.orange : Palette.gold)
                    .frame(width: 7, height: 7)
                Text(status)
                    .font(.arabic(13))
                    .foregroundStyle(Palette.textSecondary)
                Spacer()
                Button {
                    Haptics.impact()
                    Task { await store.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Palette.gold)
                        .symbolEffect(.rotate, isActive: store.isRefreshing)
                        .frame(width: 44, height: 32)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .disabled(store.isRefreshing)
                .accessibilityLabel("تحديث الأسعار")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .surfaceCard()
    }

    private func unitText(_ text: String, code: String) -> some View {
        HStack(spacing: 5) {
            MoneyText(text: text, size: 16, weight: .semibold, unit: code == "SAR" ? .riyal : .none, symbolColor: Palette.gold)
            if code != "SAR" { Text(code).font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.textSecondary) }
        }
    }

    private var status: String {
        guard let snapshot = store.snapshot else {
            return store.lastRefreshFailed ? "تعذّر جلب الأسعار. تحقق من الاتصال." : "جارٍ جلب الأسعار…"
        }
        let formatter = DateFormatter()
        formatter.locale = .qirat
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        let time = formatter.string(from: snapshot.date)
        return store.lastRefreshFailed
            ? "دون اتصال. آخر تحديث: \(time)"
            : "آخر تحديث: \(time) · \(snapshot.source.title)"
    }

    private func swap() {
        Haptics.impact()
        withAnimation(.snappy(duration: 0.35)) {
            (from, to) = (to, from)
            swaps += 1
        }
    }

    /// اختيار العملة الموجودة في الطرف الآخر يعكس العملتين.
    private func select(_ code: String, for side: Side) {
        let other = side == .from ? to : from
        if code == other {
            swap()
        } else if side == .from {
            from = code
        } else {
            to = code
        }
    }

    private func fraction(_ value: Decimal, code: String) -> Int {
        value > 0 && value < 1 ? 6 : CurrencyCatalog.currency(code).fractionDigits
    }

    private func format(_ value: Decimal, code: String) -> String {
        value.amountText(minFraction: 2, maxFraction: fraction(value, code: code))
    }

    private static func makeStore() -> RatesStore {
        #if DEBUG
        if LaunchOptions.demo != nil {
            return RatesStore(service: SampleRates(), cacheURL: .temporaryDirectory.appending(path: "sample-rates.json"))
        }
        #endif
        return RatesStore()
    }
}
