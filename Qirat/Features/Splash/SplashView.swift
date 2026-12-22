import SwiftUI

/// عملة ذهبية تدور ثم تستقر على رمز الريال، وتكشف الواجهة خلال أقل من ثانيتين.
struct SplashView: View {
    let onReveal: () -> Void
    let onFinish: () -> Void

    @State private var hasStarted = false
    @State private var showsName = false
    @State private var isLeaving = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Palette.splash
            RadialGradient(
                colors: [Palette.cardTop.opacity(0.9), .clear], center: .center, startRadius: 0, endRadius: 380
            )
            CoinView(spins: !reduceMotion) { start() }
                .frame(width: 330, height: 330)
                .scaleEffect(isLeaving && !reduceMotion ? 1.7 : 1)
                .offset(y: -40)
            Text("قيراط")
                .font(.arabic(38, .bold))
                .foregroundStyle(Palette.metal)
                .opacity(showsName ? 1 : 0)
                .offset(y: showsName ? 150 : 166)
        }
        .ignoresSafeArea()
        .opacity(isLeaving ? 0 : 1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("قيراط")
        .task {
            // إن تأخر أول إطار ثلاثي الأبعاد فلا نُبقي المستخدم منتظراً.
            try? await Task.sleep(for: .seconds(0.7))
            start()
        }
    }

    private func start() {
        guard !hasStarted else { return }
        hasStarted = true
        Task {
            try? await Task.sleep(for: .seconds(reduceMotion ? 0 : 0.55))
            withAnimation(.smooth(duration: 0.45)) { showsName = true }
            try? await Task.sleep(for: .seconds(reduceMotion ? 0.7 : 0.75))
            guard LaunchOptions.demo != .splash else { return }
            Haptics.tap()
            onReveal()
            withAnimation(.easeIn(duration: 0.3)) { isLeaving = true } completion: { onFinish() }
        }
    }
}
