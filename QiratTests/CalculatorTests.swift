import XCTest
@testable import Qirat

final class CalculatorTests: XCTestCase {
    private func d(_ text: String) -> Decimal { Decimal(string: text, locale: .posix)! }

    func testAddingVAT() {
        let result = VATResult.adding(to: 100)
        XCTAssertEqual(result.tax, 15)
        XCTAssertEqual(result.total, 115)
        XCTAssertEqual(VATResult.adding(to: d("0.10")).tax, d("0.02"))
    }

    func testExtractingVATAlwaysSumsToTheTotal() {
        XCTAssertEqual(VATResult.extracting(from: 115).base, 100)
        for total in ["100", "99.99", "0.01", "1234.56", "999999999999.99"] {
            let result = VATResult.extracting(from: d(total))
            XCTAssertEqual(result.base + result.tax, d(total))
        }
        XCTAssertEqual(VATResult.extracting(from: 100).base, d("86.96"))
        XCTAssertEqual(VATResult.extracting(from: 100).tax, d("13.04"))
    }

    func testDiscount() {
        let result = DiscountResult(price: 1899, percent: 25)
        XCTAssertEqual(result.savings, d("474.75"))
        XCTAssertEqual(result.final, d("1424.25"))
        XCTAssertEqual(DiscountResult(price: 50, percent: 100).final, 0)
        XCTAssertEqual(DiscountResult(price: 50, percent: 140).final, 0)
    }

    func testPercentages() {
        XCTAssertEqual(Percentage.portion(d("7.5"), of: 84000), 6300)
        XCTAssertEqual(Percentage.ratio(25, of: 200), d("12.5"))
        XCTAssertNil(Percentage.ratio(5, of: 0))
    }

    func testTypingAnAmount() {
        var input = AmountInput()
        XCTAssertEqual(input.display, "0")
        for digit in [1, 2, 5, 0, 0] { input.append(digit: digit) }
        XCTAssertEqual(input.display, "12,500")
        input.appendSeparator()
        XCTAssertEqual(input.display, "12,500.")
        input.append(digit: 5)
        input.append(digit: 0)
        XCTAssertFalse(input.append(digit: 1))
        XCTAssertFalse(input.appendSeparator())
        XCTAssertEqual(input.display, "12,500.50")
        XCTAssertEqual(input.value, d("12500.5"))
        for _ in 0..<8 { input.deleteLast() }
        XCTAssertTrue(input.isEmpty)
    }

    func testPastingArabicAndWesternText() {
        var input = AmountInput()
        XCTAssertTrue(input.replace(with: "١٬٢٥٠٫٧٥"))
        XCTAssertEqual(input.raw, "1250.75")
        XCTAssertTrue(input.replace(with: "SAR 3,400.999"))
        XCTAssertEqual(input.raw, "3400.99")
        XCTAssertFalse(input.replace(with: "بدون أرقام"))
        XCTAssertFalse(input.replace(with: "-5"))
        XCTAssertEqual(input.raw, "3400.99")
    }

    func testPastingTextWithRiyalAbbreviation() {
        var input = AmountInput()
        XCTAssertTrue(input.replace(with: "1,250.75 ر.س"))
        XCTAssertEqual(input.raw, "1250.75")
    }

    func testFormatting() {
        XCTAssertEqual(d("1234567.5").amountText(), "1,234,567.50")
        XCTAssertEqual(d("1234567.5").plain(), "1234567.5")
    }

    @MainActor
    func testDiscountCannotExceedOneHundred() {
        let model = CalculatorModel()
        model.tool = .discount
        model.activeField = .second
        var input = model.activeInput
        [9, 9].forEach { input.append(digit: $0) }
        model.activeInput = input
        input.append(digit: 9)
        model.activeInput = input
        XCTAssertEqual(model.discountPercent.raw, "99")
    }
}
