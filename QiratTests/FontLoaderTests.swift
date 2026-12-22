import UIKit
import XCTest
@testable import Qirat

final class FontLoaderTests: XCTestCase {
    /// خط اختبار صغير فيه حرف واحد، مجمّع بالأداة `scripts/pack_fonts.py`.
    private let pack = Data(base64Encoded: """
        UUZOMQAAAdv0O70KZ28qSR3Y+lC3wCPCTzLSbxPcUSNHUNHmAUE6BapzOOT+c0ZdOPF+HtckVA7gDksTOSGaLztpqhCg7+P/WvdP
        dYDOY1VVY5C/B2b8P4fbqFKO04vpixFe1xPV4Eqp7rCJ94sX08Koml7BWC4mhqW57CIJ1SttPwnOyRZpLZJkUl7m8ZnM8KAdyNQ6
        0umEEuGs3EXaPBqO3y/IKl/TRGOetlRhZ4mzbcXZGrG0sNPG6+SATZLxhRe52lZPGiY89wMS5vlAUV2uxr0mktAlxjNe1LIzm/+W
        gUsBk1/NozWuKsLo2B4XRed2Fs8HrllMixPGHUuz6kQBPcq7QhB40bhnMCCg1OhhbZNh/GdVDEVpQ/OMTFVqs6zPPdZc4nDyBC6m
        0O8b3lnzSF484e/brn4Num04GZTgQftrDQ9mWnfO2n5ZKZMju5YHxoMbQAgWDesVJzaR7QM9yktSv51/HaO20fguEwhqQ6I18gqr
        GXy3vIwbN7g3rTVAeXhlNGb8uGstV1F76for/Ot95nVVwSPwVkr30OsingfJvLW/fguaz4PDdDB2pqeeNbQeUixxc6CxrzOfWoGN
        KpSatKH9n6EGxliKIgNArd79RrrznzqneWSWDRBBQZ1q
        """, options: .ignoreUnknownCharacters)!

    func testPackedFontBecomesUsable() {
        XCTAssertNil(UIFont(name: "QiratTest-Regular", size: 12))
        FontLoader.register(pack)
        XCTAssertNotNil(UIFont(name: "QiratTest-Regular", size: 12))
    }

    func testDamagedPackIsIgnored() {
        XCTAssertTrue(FontLoader.unpack(Data("nope".utf8)).isEmpty)
        XCTAssertTrue(FontLoader.unpack(pack.dropLast(10)).isEmpty)
    }
}
