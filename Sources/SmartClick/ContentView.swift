#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ContentView: View {
    @AppStorage("isLoggedIn") private var isLoggedIn: Bool = false
    @AppStorage("isOnboardingCompleted") private var isOnboardingCompleted: Bool = false
    @AppStorage("appTheme") private var appTheme: String = {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "appTheme") == nil {
            if defaults.bool(forKey: "isDarkMode") {
                return "dark"
            } else {
                return "system"
            }
        }
        return defaults.string(forKey: "appTheme") ?? "system"
    }()
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"

    @StateObject private var samsungController = SamsungTizenController()
    @StateObject private var lgController = LgWebOsController()
    @StateObject private var rokuController = RokuController()
    @StateObject private var sonyController = SonyController()
    @StateObject private var vizioController = VizioController()
    @StateObject private var androidTvController = AndroidTvController()
    @StateObject private var panasonicController = PanasonicController()
    @StateObject private var philipsController = PhilipsController()
    @ObservedObject private var deviceStore = TvDeviceStore.shared
    @ObservedObject private var localization = LocalizationManager.shared
    @Environment(\.scenePhase) private var scenePhase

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
                                Text("Roku").tag("roku")
                                Text("Sony Bravia").tag("sony")
                                Text("Vizio SmartCast").tag("vizio")
                                Text("Android TV").tag("androidtv")
                                Text("Panasonic Viera").tag("panasonic")
                                Text("Philips JointSpace").tag("philips")
                            }
                            .pickerStyle(.menu)
                            .padding()

                            if tvProtocol == "samsung" {
                                RemoteView(controller: samsungController)
                            } else if tvProtocol == "lg" {
                                RemoteView(controller: lgController)
                            } else if tvProtocol == "sony" {
                                RemoteView(controller: sonyController)
                            } else if tvProtocol == "vizio" {
                                RemoteView(controller: vizioController)
                            } else if tvProtocol == "androidtv" {
                                RemoteView(controller: androidTvController)
                            } else if tvProtocol == "panasonic" {
                                RemoteView(controller: panasonicController)
                            } else if tvProtocol == "philips" {
                                RemoteView(controller: philipsController)
                            } else {
                                RemoteView(controller: rokuController)
                            }
                        }
                    }
                    .tabItem {
                        Label(localization.localized("tab_remote"), systemImage: "tv.fill")
                    }

                    Group {
                        if tvProtocol == "androidtv" || tvProtocol == "philips" {
                            Text(localization.localized("not_supported"))
                        } else {
                            AppsView(
                                samsungController: samsungController,
                                lgController: lgController,
                                rokuController: rokuController,
                                sonyController: sonyController,
                                vizioController: vizioController,
                                panasonicController: panasonicController
                            )
                        }
                    }
                        .tabItem {
                            Label(localization.localized("tab_apps"), systemImage: "square.grid.2x2.fill")
                        }

                    CastView()
                        .tabItem {
                            Label(localization.localized("tab_cast"), systemImage: "tv.badge.wifi")
                        }

                    SettingsView()
                        .tabItem {
                            Label(localization.localized("tab_settings"), systemImage: "gearshape.fill")
                        }
                }
                .onAppear {
                    syncAndConnect()
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { reconnectIfFailed() }
                }
                .onChange(of: tvProtocol) { _, _ in
                    connectActiveDevice()
                }
                .onChange(of: activeKey) { _, _ in
                    if let active = deviceStore.devices.first(where: { $0.isActive }) {
                        if active.protocolType != tvProtocol {
                            tvProtocol = active.protocolType
                        } else {
                            connectActiveDevice()
                        }
                    }
                }
            }
        }
        .preferredColorScheme(currentColorScheme)
    }

    var currentColorScheme: ColorScheme? {
        switch appTheme {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    private var activeKey: String {
        let a = deviceStore.devices.first(where: { $0.isActive })
        return "\(a?.id ?? "")|\(a?.ipAddress ?? "")|\(a?.protocolType ?? "")"
    }

    private func syncAndConnect() {
        if let active = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first {
            tvProtocol = active.protocolType
        }
        connectActiveDevice()
    }

    private func reconnectIfFailed() {
        let state: TvConnectionState
        switch tvProtocol {
        case "samsung": state = samsungController.connectionState
        case "lg": state = lgController.connectionState
        case "sony": state = sonyController.connectionState
        case "vizio": state = vizioController.connectionState
        case "androidtv": state = androidTvController.connectionState
        case "panasonic": state = panasonicController.connectionState
        case "philips": state = philipsController.connectionState
        default: state = rokuController.connectionState
        }
        if case .error = state { connectActiveDevice() }
    }

    private func connectActiveDevice() {
        let active = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first
        let ip = active?.ipAddress ?? ""
        guard !ip.isEmpty else { return }
        print("📺 [AppStartup] Connecting to \(ip) with active protocol: \(tvProtocol)")
        Task {
            await samsungController.disconnect()
            await lgController.disconnect()
            await rokuController.disconnect()
            await sonyController.disconnect()
            await vizioController.disconnect()
            await androidTvController.disconnect()
            await panasonicController.disconnect()
            await philipsController.disconnect()
            if tvProtocol == "samsung" {
                await samsungController.connect(ipAddress: ip)
            } else if tvProtocol == "lg" {
                await lgController.connect(ipAddress: ip)
            } else if tvProtocol == "sony" {
                await sonyController.connect(ipAddress: ip)
            } else if tvProtocol == "vizio" {
                await vizioController.connect(ipAddress: ip)
            } else if tvProtocol == "androidtv" {
                await androidTvController.connect(ipAddress: ip)
            } else if tvProtocol == "panasonic" {
                await panasonicController.connect(ipAddress: ip)
            } else if tvProtocol == "philips" {
                await philipsController.connect(ipAddress: ip)
            } else {
                await rokuController.connect(ipAddress: ip)
            }
        }
    }
}
#endif
