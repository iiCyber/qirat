import SwiftUI

struct RootView: View {
    private enum Page: Hashable { case calculators, converter }

    @State private var page: Page = [.fx, .picker].contains(LaunchOptions.demo) ? .converter : .calculators
    @State private var showsSplash = !LaunchOptions.skipsSplash
    @State private var isRevealed = LaunchOptions.skipsSplash

    var body: some View {
        ZStack {
            TabView(selection: $page) {
                Tab("الحاسبات", systemImage: "percent", value: Page.calculators) {
                    CalculatorsView()
                }
                Tab("العملات", systemImage: "arrow.left.arrow.right", value: Page.converter) {
                    ConverterView()
                }
            }
            .scaleEffect(isRevealed ? 1 : 0.96)
            .accessibilityHidden(showsSplash)

            if showsSplash {
                SplashView(
                    onReveal: { withAnimation(.smooth(duration: 0.4)) { isRevealed = true } },
                    onFinish: { showsSplash = false }
                )
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .onChange(of: page) { Haptics.selection() }
    }
}
