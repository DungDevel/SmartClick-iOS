#if canImport(SwiftUI)
import SwiftUI

struct OnboardingContainerView: View {
    @Binding var isOnboardingCompleted: Bool
    @State private var showSplash = true
    @State private var step = 0
    @State private var selectedBrand = "samsung"
    @State private var ipAddress = ""
    @AppStorage("isLoggedIn") private var isLoggedIn = false

    var body: some View {
        Group {
            if showSplash {
                SplashView(isFinished: $showSplash)
            } else if !isLoggedIn {
                LoginView(isLoggedIn: $isLoggedIn)
            } else {
                TabView(selection: $step) {
                    WelcomeView(onNext: { step = 1 })
                        .tag(0)
                    LanguageSelectionView(onNext: { step = 2 })
                        .tag(1)
                    BrandSelectionView(selectedBrand: $selectedBrand, onNext: { step = 3 })
                        .tag(2)
                    NavigationView {
                    ManualIpInputView(ipAddress: $ipAddress, selectedBrand: $selectedBrand, onFinish: {
                        isOnboardingCompleted = true
                    })
                    }
                    .navigationViewStyle(.stack)
                    .tag(3)
                }
                .tabViewStyle(PageTabViewStyle())
                .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .always))
            }
        }
    }
}
#endif
