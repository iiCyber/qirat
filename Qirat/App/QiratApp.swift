import SwiftUI

@main
struct QiratApp: App {
    @AppStorage("theme") private var theme: Theme = .system

    init() {
        FontLoader.registerBundledFonts()
        TabBarStyle.apply()
        Haptics.prepare()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, .qirat)
                .preferredColorScheme(theme.colorScheme)
                .tint(Palette.gold)
        }
    }
}
