#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AppsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"

    @ObservedObject var samsungController: SamsungTizenController
    @ObservedObject var lgController: LgWebOsController
    @ObservedObject var rokuController: RokuController

    @State private var apps: [TvAppModel] = []
    @State private var isLoading: Bool = true
    @State private var errorMessage: String? = nil
    @State private var alertMessage: String? = nil

    var isConnected: Bool {
        if tvProtocol == "samsung" {
            if case .connected = samsungController.connectionState { return true }
        } else if tvProtocol == "lg" {
            if case .connected = lgController.connectionState { return true }
        } else {
            if case .connected = rokuController.connectionState { return true }
        }
        return false
    }

    var body: some View {
        NavigationView {
            Group {
                if tvProtocol == "sony" || tvProtocol == "vizio" || tvProtocol == "androidtv" {
                    VStack(spacing: 16) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text(localization.localized("not_supported"))
                            .font(.headline)
                    }
                } else if !isConnected {
                    VStack(spacing: 16) {
                        Image(systemName: "tv.slash")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text(localization.localized("apps_no_tv_title"))
                            .font(.headline)
                        Text(localization.localized("apps_no_tv_description"))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else if isLoading {
                    ProgressView(localization.localized("channels_apps_loading"))
                } else if let err = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text(localization.localized("channels_apps_error_unknown"))
                            .font(.headline)
                        Text(err)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Button(localization.localized("channels_apps_retry")) {
                            loadApps()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if apps.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text(localization.localized("channels_apps_empty"))
                            .font(.headline)
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            HStack {
                                Image(systemName: "megaphone.fill")
                                    .foregroundColor(.accentColor)
                                Text(localization.localized("ad_label"))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Spacer()
                                Text("Ad")
                                    .font(.caption2)
                                    .padding(4)
                                    .background(Color.secondary.opacity(0.2))
                                    .cornerRadius(4)
                            }
                            .padding()
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(12)

                            Text(localization.localized("your_tv_apps"))
                                .font(.headline)

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 12)], spacing: 12) {
                                ForEach(apps) { app in
                                    Button(action: {
                                        Task { await launchApp(app) }
                                    }) {
                                        VStack(spacing: 8) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 16)
                                                    .fill(Color.accentColor.opacity(0.2))
                                                    .frame(height: 70)
                                                Text(String(app.name.prefix(2)))
                                                    .font(.title2.bold())
                                                    .foregroundColor(.accentColor)
                                            }
                                            Text(app.name)
                                                .font(.caption)
                                                .lineLimit(1)
                                        }
                                    }
                                }
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle(localization.localized("tab_channels"))
            .onAppear {
                loadApps()
            }
            .onChange(of: lgController.installedApps) { _, _ in
                if tvProtocol == "lg" {
                    filterInstalledApps()
                }
            }
            .onChange(of: rokuController.installedApps) { _, _ in
                if tvProtocol == "roku" {
                    filterRokuApps()
                }
            }
            .alert(item: Binding<AlertItem?>(
                get: { alertMessage.map { AlertItem(message: $0) } },
                set: { _ in alertMessage = nil }
            )) { item in
                Alert(title: Text(localization.localized("notice")), message: Text(item.message), dismissButton: .default(Text(localization.localized("ok_btn"))))
            }
        }
    }

    private func loadApps() {
        isLoading = true
        errorMessage = nil

        let allApps = ChannelCatalog.loadChannels()
        DispatchQueue.main.async {
            self.isLoading = false
            if tvProtocol == "lg" {
                self.filterInstalledApps()
            } else if tvProtocol == "roku" {
                self.filterRokuApps()
            } else {
                self.apps = allApps
            }
        }
    }

    private func filterInstalledApps() {
        let allApps = ChannelCatalog.loadChannels()
        if lgController.installedApps.isEmpty {
            self.apps = allApps
        } else {
            let installedIds = Set(lgController.installedApps.map { $0.appId })
            self.apps = allApps.filter { app in
                guard let lgId = app.protocolIds["lgwebos"] else { return false }
                return installedIds.contains(lgId)
            }
        }
    }

    private func filterRokuApps() {
        let allApps = ChannelCatalog.loadChannels()
        if rokuController.installedApps.isEmpty {
            self.apps = allApps
        } else {
            let installedIds = Set(rokuController.installedApps.map { $0.appId })
            self.apps = allApps.filter { app in
                guard let rokuId = app.protocolIds["roku"] else { return false }
                return installedIds.contains(rokuId)
            }
        }
    }

    private func launchApp(_ app: TvAppModel) async {
        let protocolKey = tvProtocol == "samsung" ? "samsung" : (tvProtocol == "lg" ? "lgwebos" : "roku")
        guard let appId = app.protocolIds[protocolKey] else {
            alertMessage = localization.localized("channels_app_launch_failed")
            return
        }

        if tvProtocol == "samsung" {
            let success = await samsungController.launchApp(appId: appId)
            if success {
                alertMessage = localization.localized("channels_app_launch_success")
                ConnectionLogStore.shared.addLog("Apps: Successfully sent launch command for Samsung app \(app.name) (ID: \(appId))")
            } else {
                alertMessage = localization.localized("channels_app_launch_failed")
                ConnectionLogStore.shared.addLog("Apps: Failed to launch Samsung app \(app.name) (ID: \(appId))")
            }
        } else if tvProtocol == "lg" {
            let success = await lgController.launchApp(appId: appId)
            if success {
                alertMessage = localization.localized("channels_app_launch_success")
                ConnectionLogStore.shared.addLog("Apps: Successfully sent launch command for LG app \(app.name) (ID: \(appId))")
            } else {
                alertMessage = localization.localized("channels_app_launch_failed")
                ConnectionLogStore.shared.addLog("Apps: Failed to launch LG app \(app.name) (ID: \(appId))")
            }
        } else {
            let success = await rokuController.launchApp(appId: appId)
            if success {
                alertMessage = localization.localized("channels_app_launch_success")
                ConnectionLogStore.shared.addLog("Apps: Successfully sent launch command for Roku app \(app.name) (ID: \(appId))")
            } else {
                alertMessage = localization.localized("channels_app_launch_failed")
                ConnectionLogStore.shared.addLog("Apps: Failed to launch Roku app \(app.name) (ID: \(appId))")
            }
        }
    }
}
#endif
