import SwiftUI

struct CurrencyPicker: View {
    let selected: String
    /// العملات المتوفرة أسعارها، أو `nil` قبل أول تحديث.
    let available: [String]?
    let onSelect: (String) -> Void

    @State private var query = ""
    @FocusState private var isSearching: Bool
    @Environment(\.dismiss) private var dismiss

    private var sections: [(title: String, items: [Currency])] {
        let matches = CurrencyCatalog.search(query).filter { available?.contains($0.code) ?? true }
        guard query.isEmpty else { return [("النتائج", matches)] }
        let pinned = CurrencyCatalog.gulf + CurrencyCatalog.popular
        return [
            ("الخليجية", matches.filter { CurrencyCatalog.gulf.contains($0.code) }),
            ("الأكثر استخداماً", matches.filter { CurrencyCatalog.popular.contains($0.code) }),
            ("بقية العملات", matches.filter { !pinned.contains($0.code) }
                .sorted { $0.name.compare($1.name, locale: .qirat) == .orderedAscending }),
        ]
    }

    var body: some View {
        VStack(spacing: 0) {
            searchField
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 8)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sections, id: \.title) { section in
                        if !section.items.isEmpty {
                            Text(section.title)
                                .font(.arabic(14, .bold))
                                .foregroundStyle(Palette.gold)
                                .padding(.top, 16)
                                .padding(.bottom, 4)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(section.items, content: row)
                        }
                    }
                    if sections.allSatisfy(\.items.isEmpty) {
                        Text("لا توجد عملة بهذا الاسم")
                            .font(.arabic(16))
                            .foregroundStyle(Palette.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(Palette.background)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(Palette.gold)
            TextField("ابحث باسم العملة أو الدولة أو الرمز", text: $query)
                .font(.arabic(16))
                .foregroundStyle(Palette.text)
                .focused($isSearching)
                .autocorrectionDisabled()
                .submitLabel(.search)
            if !query.isEmpty {
                Button { query = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Palette.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("مسح البحث")
            }
        }
        .padding(.horizontal, 16)
        .frame(height: 50)
        .background(Palette.surface, in: .capsule)
        .overlay(Capsule().strokeBorder(isSearching ? Palette.gold : Palette.hairline, lineWidth: 1))
    }

    private func row(_ currency: Currency) -> some View {
        Button {
            Haptics.selection()
            onSelect(currency.code)
            dismiss()
        } label: {
            HStack(spacing: 14) {
                Text(currency.flag).font(.system(size: 28))
                VStack(alignment: .leading, spacing: 2) {
                    Text(currency.name).font(.arabic(16, .medium)).foregroundStyle(Palette.text)
                    Text(currency.code).font(.system(size: 13, weight: .medium)).foregroundStyle(Palette.textSecondary)
                }
                Spacer()
                if currency.code == "SAR" {
                    RiyalSymbol(fontSize: 18).foregroundStyle(Palette.gold)
                } else {
                    Text(currency.symbol).font(.system(size: 16, weight: .medium)).foregroundStyle(Palette.gold)
                }
                if currency.code == selected {
                    Image(systemName: "checkmark").font(.system(size: 14, weight: .bold)).foregroundStyle(Palette.gold)
                }
            }
            .frame(height: 60)
            .contentShape(.rect)
            .overlay(alignment: .bottom) { Rectangle().fill(Palette.hairline.opacity(0.7)).frame(height: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(currency.code == selected ? .isSelected : [])
    }
}
