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
    @ObservedObject private var deviceStore = TvDeviceStore.shared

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
                    syncAndConnect()
                }
                .onChange(of: tvProtocol) { oldValue, newValue in
                    connectActiveDevice()
                }
            }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }

    private func syncAndConnect() {
        if let active = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first {
            tvProtocol = active.protocolType
        }
        connectActiveDevice()
    }

    private func connectActiveDevice() {
        let active = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first
        let ip = active?.ipAddress ?? ""
        guard !ip.isEmpty else { return }
        print("📺 [AppStartup] Connecting to \(ip) with active protocol: \(tvProtocol)")
        Task {
            if tvProtocol == "samsung" {
                if case .disconnected = samsungController.connectionState {
                    await samsungController.connect(ipAddress: ip)
                }
            } else {
                if case .disconnected = lgController.connectionState {
                    await lgController.connect(ipAddress: ip)
                }
            }
        }
    }
}
#endif
