import SwiftUI

/// لوحة أرقام غربية ثابتة أسفل الصفحة. ضغطة مطوّلة على زر الحذف تمسح الرقم كاملاً.
struct Keypad: View {
    @Binding var input: AmountInput

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 8) {
            ForEach([1, 4, 7], id: \.self) { first in
                GridRow {
                    ForEach(first..<first + 3, id: \.self) { digit($0) }
                }
            }
            GridRow {
                key { type { $0.appendSeparator() } } label: { Text(".") }
                    .accessibilityLabel("فاصلة عشرية")
                digit(0)
                deleteKey
            }
        }
        .environment(\.layoutDirection, .leftToRight)
        .padding(.horizontal, 20)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background {
            Palette.background
                .mask(LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: UnitPoint(x: 0.5, y: 0.06)))
                .ignoresSafeArea()
        }
    }

    private func digit(_ value: Int) -> some View {
        key { type { $0.append(digit: value) } } label: { Text(verbatim: "\(value)") }
    }

    private var deleteKey: some View {
        key {
            Haptics.tap()
            input.deleteLast()
        } label: {
            Image(systemName: "delete.left").font(.system(size: 21, weight: .regular))
        }
        .simultaneousGesture(LongPressGesture(minimumDuration: 0.45).onEnded { _ in
            Haptics.impact()
            input.clear()
        })
        .accessibilityLabel("حذف")
        .accessibilityAction(named: "مسح الكل") { input.clear() }
    }

    private func key(action: @escaping () -> Void, @ViewBuilder label: () -> some View) -> some View {
        Button(action: action, label: label).buttonStyle(KeyStyle())
    }

    private func type(_ change: (inout AmountInput) -> Bool) {
        if change(&input) { Haptics.tap() } else { Haptics.warning() }
    }
}

private struct KeyStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 25, weight: .regular).monospacedDigit())
            .foregroundStyle(Palette.text)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(configuration.isPressed ? Palette.hairline : Palette.surface, in: .rect(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Palette.hairline.opacity(0.7), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
            .contentShape(.rect(cornerRadius: 16))
    }
}
