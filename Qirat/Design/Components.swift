import SwiftUI
import UIKit

/// عنوان الصفحة مع زر الوضع: ضغطة للتبديل المباشر، وضغطة مطوّلة لخيار النظام.
struct PageHeader: View {
    let title: String

    @AppStorage("theme") private var theme: Theme = .system
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack {
            Text(title)
                .font(.arabic(30, .bold))
                .foregroundStyle(Palette.text)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Menu {
                Picker("المظهر", selection: $theme) {
                    ForEach(Theme.allCases) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
            } label: {
                Image(systemName: colorScheme == .dark ? "moon.fill" : "sun.max.fill")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(Palette.gold)
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: 44, height: 44)
                    .glassEffect(.regular.interactive(), in: .circle)
            } primaryAction: {
                Haptics.impact()
                theme = colorScheme == .dark ? .light : .dark
            }
            .accessibilityLabel("تبديل الوضع النهاري والليلي")
        }
    }
}

/// مبلغ برقم ثابت العرض، ورمز الريال على يساره كما في دليل البنك المركزي السعودي.
struct MoneyText: View {
    enum Unit: Equatable { case riyal, percent, none }

    let text: String
    let size: CGFloat
    var weight: Font.Weight = .medium
    var unit: Unit = .riyal
    var symbolColor: Color?

    /// يصغر الخط مع طول الرقم حتى يبقى الرمز والرقم متناسبين في سطر واحد.
    private var fittedSize: CGFloat {
        size >= 30 ? size * min(1, 11 / CGFloat(max(text.count, 1))) : size
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: fittedSize * 0.18) {
            if unit == .riyal {
                RiyalSymbol(fontSize: fittedSize)
                    .foregroundStyle(symbolColor.map(AnyShapeStyle.init) ?? AnyShapeStyle(.foreground))
            }
            Text(unit == .percent ? "\(text)%" : text)
                .font(.amount(fittedSize, weight))
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .environment(\.layoutDirection, .leftToRight)
        .animation(.snappy(duration: 0.2), value: text)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unit == .riyal ? "\(text) ريال سعودي" : unit == .percent ? "\(text) بالمئة" : text)
    }
}

struct CopyButton: View {
    let value: String
    let label: String
    var color: Color = Palette.cardGold

    @State private var copies = 0
    @State private var isConfirmed = false

    var body: some View {
        Button {
            UIPasteboard.general.string = value
            Haptics.success()
            copies += 1
        } label: {
            Image(systemName: isConfirmed ? "checkmark" : "square.on.square")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(color)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("نسخ \(label)")
        .task(id: copies) {
            guard copies > 0 else { return }
            isConfirmed = true
            try? await Task.sleep(for: .seconds(1.2))
            if !Task.isCancelled { isConfirmed = false }
        }
    }
}

struct SegmentedPicker<Value: Hashable>: View {
    let options: [(value: Value, title: String)]
    @Binding var selection: Value
    var height: CGFloat = 46

    @Namespace private var namespace

    var body: some View {
        HStack(spacing: 4) {
            ForEach(options, id: \.value) { option in
                let isSelected = option.value == selection
                Button {
                    guard !isSelected else { return }
                    Haptics.selection()
                    withAnimation(.snappy(duration: 0.28)) { selection = option.value }
                } label: {
                    Text(option.title)
                        .font(.arabic(15, isSelected ? .bold : .medium))
                        .foregroundStyle(isSelected ? Palette.onSelection : Palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity)
                        .frame(height: height - 8)
                        .background {
                            if isSelected {
                                Capsule()
                                    .fill(Palette.selection)
                                    .matchedGeometryEffect(id: "selection", in: namespace)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .padding(4)
        .background(Palette.surface, in: .capsule)
        .overlay(Capsule().strokeBorder(Palette.hairline, lineWidth: 1))
    }
}

/// حقل مبلغ يُكتب فيه من لوحة الأرقام داخل التطبيق.
struct AmountField: View {
    let title: String
    @Binding var input: AmountInput
    let unit: MoneyText.Unit
    let isActive: Bool
    let onActivate: () -> Void

    var body: some View {
        HStack {
            Text(title)
                .font(.arabic(16, .medium))
                .foregroundStyle(Palette.textSecondary)
            Spacer(minLength: 12)
            HStack(spacing: 5) {
                MoneyText(text: input.display, size: 24, weight: .semibold, unit: unit, symbolColor: Palette.gold)
                    .foregroundStyle(input.isEmpty ? Palette.textSecondary.opacity(0.6) : Palette.text)
                Caret().opacity(isActive ? 1 : 0)
            }
            .environment(\.layoutDirection, .leftToRight)
        }
        .padding(.horizontal, 18)
        .frame(height: 62)
        .background(Palette.surface, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(isActive ? Palette.gold : Palette.hairline, lineWidth: isActive ? 1.5 : 1)
        }
        .contentShape(.rect(cornerRadius: 20))
        .onTapGesture {
            guard !isActive else { return }
            Haptics.selection()
            onActivate()
        }
        .amountEditingMenu(input: $input)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(input.display)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}

struct Caret: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.55)) { context in
            Capsule()
                .fill(Palette.gold)
                .frame(width: 2, height: 24)
                .opacity(Int(context.date.timeIntervalSinceReferenceDate / 0.55).isMultiple(of: 2) ? 1 : 0)
        }
        .accessibilityHidden(true)
    }
}

extension View {
    func amountEditingMenu(input: Binding<AmountInput>) -> some View {
        contextMenu {
            Button("لصق", systemImage: "doc.on.clipboard") {
                if let text = UIPasteboard.general.string, input.wrappedValue.replace(with: text) {
                    Haptics.success()
                } else {
                    Haptics.warning()
                }
            }
            Button("نسخ", systemImage: "square.on.square") {
                UIPasteboard.general.string = input.wrappedValue.raw
                Haptics.success()
            }
            Button("مسح", systemImage: "xmark.circle", role: .destructive) {
                input.wrappedValue.clear()
            }
        }
    }

    /// بطاقة خضراء معدنية بحافة ذهبية دقيقة.
    func bankCard() -> some View {
        background {
            RoundedRectangle(cornerRadius: 28)
                .fill(LinearGradient(
                    colors: [Palette.cardTop, Palette.cardMiddle, Palette.cardBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
                .overlay {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(RadialGradient(
                            colors: [.white.opacity(0.13), .clear],
                            center: UnitPoint(x: 0.15, y: 0),
                            startRadius: 0,
                            endRadius: 320
                        ))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 28)
                        .strokeBorder(Palette.metal.opacity(0.75), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.22), radius: 18, y: 10)
        }
    }

    func surfaceCard() -> some View {
        background(Palette.surface, in: .rect(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).strokeBorder(Palette.hairline, lineWidth: 1))
    }
}
