import Foundation

/// خيارات تشغيل للمعاينة الآلية في نسخة Debug فقط، مثل: `-demo fx -skipSplash YES`.
enum LaunchOptions {
    enum Demo: String {
        case vat, percent, discount, fx, picker, splash
    }

    static var demo: Demo? {
        #if DEBUG
        UserDefaults.standard.string(forKey: "demo").flatMap(Demo.init)
        #else
        nil
        #endif
    }

    static var skipsSplash: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "skipSplash")
        #else
        false
        #endif
    }
}
