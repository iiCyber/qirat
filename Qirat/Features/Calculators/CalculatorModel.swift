import Foundation
import Observation

@MainActor
@Observable
final class CalculatorModel {
    enum Tool: Hashable { case vat, percent, discount }
    enum VATMode: Hashable { case add, extract }
    enum PercentMode: Hashable { case portion, ratio }
    enum Field: Hashable { case first, second }

    var tool: Tool = .vat { didSet { activeField = .first } }
    var vatMode: VATMode = .add
    var percentMode: PercentMode = .portion { didSet { activeField = .first } }
    var activeField: Field = .first

    var vatAmount = AmountInput()
    var portionPercent = AmountInput(maxIntegerDigits: 6, maxFractionDigits: 4)
    var portionWhole = AmountInput()
    var ratioPart = AmountInput()
    var ratioWhole = AmountInput()
    var price = AmountInput()
    var discountPercent = AmountInput(maxIntegerDigits: 3)

    /// الحقل الذي تكتب فيه لوحة الأرقام الآن.
    var activeInput: AmountInput {
        get {
            switch (tool, activeField) {
            case (.vat, _): vatAmount
            case (.percent, .first): percentMode == .portion ? portionPercent : ratioPart
            case (.percent, .second): percentMode == .portion ? portionWhole : ratioWhole
            case (.discount, .first): price
            case (.discount, .second): discountPercent
            }
        }
        set {
            switch (tool, activeField) {
            case (.vat, _): vatAmount = newValue
            case (.percent, .first):
                if percentMode == .portion { portionPercent = newValue } else { ratioPart = newValue }
            case (.percent, .second):
                if percentMode == .portion { portionWhole = newValue } else { ratioWhole = newValue }
            case (.discount, .first): price = newValue
            case (.discount, .second): setDiscount(newValue)
            }
        }
    }

    var vat: VATResult {
        vatMode == .add ? .adding(to: vatAmount.value) : .extracting(from: vatAmount.value)
    }

    var discount: DiscountResult {
        DiscountResult(price: price.value, percent: discountPercent.value)
    }

    var portion: Decimal { Percentage.portion(portionPercent.value, of: portionWhole.value) }

    var ratio: Decimal? { Percentage.ratio(ratioPart.value, of: ratioWhole.value) }

    /// الخصم لا يتجاوز 100%.
    func setDiscount(_ input: AmountInput) {
        if input.value <= 100 {
            discountPercent = input
        } else {
            Haptics.warning()
        }
    }
}
