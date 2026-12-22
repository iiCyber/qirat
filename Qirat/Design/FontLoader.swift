import CoreText
import Foundation

/// يفك حزمة الخطوط المعمّاة `Fonts.qfont` ويسجلها داخل التطبيق فقط.
///
/// ترخيص خط ثمانية يسمح بتضمينه في تطبيق مُعبّأ أو مُعمّى، ويمنع إتاحته كملفات قابلة للاستخراج.
/// الصيغة تنتجها `scripts/pack_fonts.py`: ترويسة QFN1 ثم لكل خط (طول UInt32 ثم بيانات).
enum FontLoader {
    private static let magic = Data("QFN1".utf8)
    private static let key: [UInt8] = Array("qirat.24.karat.gold.and.emerald!".utf8)

    static func registerBundledFonts() {
        guard let url = Bundle.main.url(forResource: "Fonts", withExtension: "qfont"),
              let pack = try? Data(contentsOf: url) else { return }
        register(pack)
    }

    static func register(_ pack: Data) {
        for font in unpack(pack) {
            guard let provider = CGDataProvider(data: font as CFData),
                  let graphicsFont = CGFont(provider) else { continue }
            CTFontManagerRegisterGraphicsFont(graphicsFont, nil)
        }
    }

    static func unpack(_ pack: Data) -> [Data] {
        let bytes = [UInt8](pack)
        guard bytes.starts(with: magic) else { return [] }
        var fonts: [Data] = []
        var offset = magic.count
        while offset + 4 <= bytes.count {
            let length = bytes[offset..<offset + 4].reduce(0) { $0 << 8 | Int($1) }
            offset += 4
            guard length > 0, offset + length <= bytes.count else { break }
            var chunk = Array(bytes[offset..<offset + length])
            for index in chunk.indices { chunk[index] ^= key[index % key.count] }
            if let font = try? (Data(chunk) as NSData).decompressed(using: .zlib) {
                fonts.append(font as Data)
            }
            offset += length
        }
        return fonts
    }
}
