import SwiftUI

struct CalculatorsView: View {
    @State private var model = CalculatorModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                PageHeader(title: "الحاسبات")
                SegmentedPicker(
                    options: [(.vat, "الضريبة"), (.percent, "النسبة"), (.discount, "الخصم")],
                    selection: $model.tool
                )
                Group {
                    switch model.tool {
                    case .vat: VATView(model: model)
                    case .percent: PercentView(model: model)
                    case .discount: DiscountView(model: model)
                    }
                }
                .transition(.opacity)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) { Keypad(input: $model.activeInput) }
        .background(Palette.background.ignoresSafeArea())
        .onAppear(perform: applyDemo)
    }

    private func applyDemo() {
        switch LaunchOptions.demo {
        case .vat:
            model.vatAmount.replace(with: "12500")
        case .percent:
            model.tool = .percent
            model.portionPercent.replace(with: "7.5")
            model.portionWhole.replace(with: "84000")
        case .discount:
            model.tool = .discount
            model.price.replace(with: "1899")
            model.discountPercent.replace(with: "25")
            model.activeField = .second
        default:
            break
        }
    }
}

private struct VATView: View {
    @Bindable var model: CalculatorModel

    var body: some View {
        let result = model.vat
        VStack(spacing: 14) {
            ResultCard(
                title: model.vatMode == .add ? "الإجمالي شامل الضريبة" : "المبلغ قبل الضريبة",
                value: model.vatMode == .add ? result.total : result.base,
                unit: .riyal,
                rows: [
                    model.vatMode == .add
                        ? .init(title: "المبلغ الأساسي", value: result.base)
                        : .init(title: "الإجمالي شامل الضريبة", value: result.total),
                    .init(title: "قيمة الضريبة \u{2066}15%\u{2069}", value: result.tax),
                ]
            )
            SegmentedPicker(
                options: [(.add, "إضافة الضريبة"), (.extract, "استخراج الضريبة")],
                selection: $model.vatMode
            )
            AmountField(
                title: model.vatMode == .add ? "المبلغ غير شامل" : "المبلغ الشامل",
                input: $model.vatAmount,
                unit: .riyal,
                isActive: true,
                onActivate: {}
            )
        }
    }
}

private struct PercentView: View {
    @Bindable var model: CalculatorModel

    var body: some View {
        let isPortion = model.percentMode == .portion
        VStack(spacing: 14) {
            if isPortion {
                ResultCard(title: "الناتج", value: model.portion, unit: .none, maxFraction: 4)
            } else {
                ResultCard(title: "النسبة", value: model.ratio, unit: .percent, maxFraction: 4)
            }
            SegmentedPicker(
                options: [(.portion, "نسبة من رقم"), (.ratio, "رقم من رقم")],
                selection: $model.percentMode
            )
            if isPortion {
                field("كم تساوي", $model.portionPercent, .percent, .first)
                field("من", $model.portionWhole, .none, .second)
            } else {
                field("كم يمثل", $model.ratioPart, .none, .first)
                field("من", $model.ratioWhole, .none, .second)
            }
        }
    }

    private func field(
        _ title: String, _ input: Binding<AmountInput>, _ unit: MoneyText.Unit, _ field: CalculatorModel.Field
    ) -> some View {
        AmountField(title: title, input: input, unit: unit, isActive: model.activeField == field) {
            model.activeField = field
        }
    }
}

private struct DiscountView: View {
    @Bindable var model: CalculatorModel

    private let presets = [10, 15, 20, 25, 30, 50, 70]

    var body: some View {
        let result = model.discount
        VStack(spacing: 14) {
            ResultCard(
                title: "السعر بعد الخصم",
                value: result.final,
                unit: .riyal,
                rows: [.init(title: "مقدار التوفير", value: result.savings)]
            )
            AmountField(title: "السعر الأصلي", input: $model.price, unit: .riyal, isActive: model.activeField == .first) {
                model.activeField = .first
            }
            AmountField(
                title: "نسبة الخصم",
                input: Binding(get: { model.discountPercent }, set: { model.setDiscount($0) }),
                unit: .percent,
                isActive: model.activeField == .second
            ) {
                model.activeField = .second
            }
            HStack(spacing: 6) {
                ForEach(presets, id: \.self, content: preset)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
    }

    private func preset(_ percent: Int) -> some View {
        let isSelected = !model.discountPercent.isEmpty && model.discountPercent.value == Decimal(percent)
        return Button {
            Haptics.selection()
            model.discountPercent.replace(with: String(percent))
        } label: {
            Text(verbatim: "\(percent)%")
                .font(.amount(14, isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? Palette.onSelection : Palette.text)
                .frame(maxWidth: .infinity)
                .frame(height: 38)
                .background(isSelected ? Palette.selection : Palette.surface, in: .capsule)
                .overlay(Capsule().strokeBorder(Palette.hairline, lineWidth: isSelected ? 0 : 1))
        }
        .buttonStyle(.plain)
    }
}

/// البطاقة الرئيسية: النتيجة الكبيرة ثم التفاصيل، ولكل قيمة زر نسخ.
private struct ResultCard: View {
    struct Row: Identifiable {
        let title: String
        let value: Decimal
        var id: String { title }
    }

    let title: String
    let value: Decimal?
    let unit: MoneyText.Unit
    var maxFraction = 2
    var rows: [Row] = []

    private var minFraction: Int { unit == .riyal ? 2 : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(title)
                    .font(.arabic(15, .medium))
                    .foregroundStyle(Palette.cardSecondary)
                Spacer()
                if let value {
                    CopyButton(value: value.plain(maxFraction: maxFraction), label: title)
                }
            }
            .frame(height: 44)

            MoneyText(
                text: value.map { $0.amountText(minFraction: minFraction, maxFraction: maxFraction) } ?? "—",
                size: 46,
                weight: .semibold,
                unit: value == nil ? .none : unit,
                symbolColor: Palette.cardGold
            )
            .foregroundStyle(Palette.cardText)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)

            ForEach(rows) { row in
                Rectangle()
                    .fill(Palette.cardGold.opacity(0.18))
                    .frame(height: 1)
                    .padding(.top, row.id == rows.first?.id ? 10 : 0)
                HStack(spacing: 4) {
                    Text(row.title)
                        .font(.arabic(15))
                        .foregroundStyle(Palette.cardSecondary)
                    Spacer()
                    MoneyText(text: row.value.amountText(), size: 18, symbolColor: Palette.cardGold)
                        .foregroundStyle(Palette.cardText)
                    CopyButton(value: row.value.plain(), label: row.title)
                }
                .frame(height: 46)
            }
        }
        .padding(.leading, 20)
        .padding(.trailing, 8)
        .padding(.top, 8)
        .padding(.bottom, rows.isEmpty ? 18 : 6)
        .bankCard()
    }
}
