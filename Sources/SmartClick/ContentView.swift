#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ContentView: View {
    @AppStorage("isLoggedIn") private var isLoggedIn: Bool = false
    @AppStorage("isOnboardingCompleted") private var isOnboardingCompleted: Bool = false
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"

    @StateObject private var samsungController = SamsungTizenController()
    @StateObject private var lgController = LgWebOsController()

    var body: some View {
        Group {
            if !isOnboardingCompleted || !isLoggedIn {
                OnboardingContainerView(isOnboardingCompleted: $isOnboardingCompleted)
            } else {
                TabView {
                    NavigationView {
                        VStack(spacing: 0) {
                            Picker("TV Protocol", selection: $tvProtocol) {
                                Text("Samsung Tizen").tag("samsung")
                                Text("LG webOS").tag("lg")
                            }
                            .pickerStyle(SegmentedPickerStyle())
                            .padding()

                            if tvProtocol == "samsung" {
                                RemoteView(controller: samsungController)
                            } else {
                                RemoteView(controller: lgController)
                            }
                        }
                    }
                    .tabItem {
                        Label("Remote", systemImage: "tv.fill")
                    }

                    AppsView()
                        .tabItem {
                            Label("Apps", systemImage: "square.grid.2x2.fill")
                        }

                    CastView()
                        .tabItem {
                            Label("Cast", systemImage: "tv.badge.wifi")
                        }

                    SettingsView()
                        .tabItem {
                            Label("Settings", systemImage: "gearshape.fill")
                        }
                }
                .onAppear {
                    // Auto-connect to active saved TV on launch if connected state is disconnected
                    if case .disconnected = samsungController.connectionState {
                        print("📺 [AppStartup] Auto-connecting to saved active Samsung TV at \(samsungController.manualIpInput)")
                        Task {
                            await samsungController.connect(ipAddress: samsungController.manualIpInput)
                        }
                    }
                }
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }
}
#endif
