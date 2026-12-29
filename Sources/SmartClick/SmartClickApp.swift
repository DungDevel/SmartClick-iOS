#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

@main
struct SmartClickApp: App {
    @ObservedObject private var localization = LocalizationManager.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.layoutDirection, localization.currentLanguage == .arabic ? .rightToLeft : .leftToRight)
        }
    }
}
#endif
