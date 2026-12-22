import SwiftUI

/// رمز الريال السعودي كرسم متجه، فلا يعتمد على وجود الحرف U+20C1 في أي خط.
///
/// يأخذ لون النص المحيط به، ويتحدد حجمه من حجم الخط عبر `RiyalSymbol`.
/// المسار محوّل من حزمة saudi-riyal-symbol (رخصة MIT).
struct RiyalShape: Shape {
    static let aspectRatio: CGFloat = 0.8947

    func path(in rect: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * rect.width, y: rect.minY + y * rect.height)
        }
        var path = Path()
        path.move(to: p(0.6224, 0.8859))
        path.addCurve(to: p(0.5882, 1.0000), control1: p(0.6045, 0.9213), control2: p(0.5927, 0.9597))
        path.addLine(to: p(0.9658, 0.9282))
        path.addCurve(to: p(1.0000, 0.8141), control1: p(0.9837, 0.8928), control2: p(0.9955, 0.8544))
        path.addLine(to: p(0.6224, 0.8859))
        path.closeSubpath()
        path.move(to: p(0.9658, 0.7130))
        path.addCurve(to: p(1.0000, 0.5989), control1: p(0.9837, 0.6776), control2: p(0.9955, 0.6392))
        path.addLine(to: p(0.7058, 0.6549))
        path.addLine(to: p(0.7058, 0.5473))
        path.addLine(to: p(0.9658, 0.4978))
        path.addCurve(to: p(1.0000, 0.3837), control1: p(0.9837, 0.4624), control2: p(0.9955, 0.4240))
        path.addLine(to: p(0.7058, 0.4396))
        path.addLine(to: p(0.7058, 0.0526))
        path.addCurve(to: p(0.5882, 0.1410), control1: p(0.6608, 0.0753), control2: p(0.6207, 0.1054))
        path.addLine(to: p(0.5882, 0.4620))
        path.addLine(to: p(0.4705, 0.4844))
        path.addLine(to: p(0.4705, 0.0000))
        path.addCurve(to: p(0.3529, 0.0883), control1: p(0.4255, 0.0226), control2: p(0.3854, 0.0528))
        path.addLine(to: p(0.3529, 0.5068))
        path.addLine(to: p(0.0897, 0.5568))
        path.addCurve(to: p(0.0555, 0.6709), control1: p(0.0718, 0.5922), control2: p(0.0600, 0.6306))
        path.addLine(to: p(0.3529, 0.6144))
        path.addLine(to: p(0.3529, 0.7499))
        path.addLine(to: p(0.0342, 0.8105))
        path.addCurve(to: p(0.0000, 0.9246), control1: p(0.0163, 0.8459), control2: p(0.0045, 0.8843))
        path.addLine(to: p(0.3336, 0.8612))
        path.addCurve(to: p(0.3993, 0.8220), control1: p(0.3608, 0.8561), control2: p(0.3841, 0.8417))
        path.addLine(to: p(0.4605, 0.7408))
        path.addCurve(to: p(0.4705, 0.7114), control1: p(0.4668, 0.7324), control2: p(0.4705, 0.7223))
        path.addLine(to: p(0.4705, 0.5920))
        path.addLine(to: p(0.5882, 0.5696))
        path.addLine(to: p(0.5882, 0.7848))
        path.addLine(to: p(0.9658, 0.7130))
        path.closeSubpath()
        return path
    }
}

struct RiyalSymbol: View {
    /// حجم خط الرقم المجاور.
    let fontSize: CGFloat

    var body: some View {
        let height = fontSize * 0.76
        RiyalShape()
            .frame(width: height * RiyalShape.aspectRatio, height: height)
            .alignmentGuide(.firstTextBaseline) { $0[.bottom] - fontSize * 0.03 }
            .accessibilityHidden(true)
    }
}
