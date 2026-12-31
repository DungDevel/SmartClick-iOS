#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AppsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"

    @ObservedObject var samsungController: SamsungTizenController
    @ObservedObject var lgController: LgWebOsController
    @ObservedObject var rokuController: RokuController
    @ObservedObject var sonyController: SonyController
    @ObservedObject var vizioController: VizioController
    @ObservedObject var panasonicController: PanasonicController

    @State private var apps: [TvAppModel] = []
    @State private var isLoading: Bool = true
    @State private var errorMessage: String? = nil
    @State private var alertMessage: String? = nil

    var isConnected: Bool {
        if tvProtocol == "samsung" {
            if case .connected = samsungController.connectionState { return true }
        } else if tvProtocol == "lg" {
            if case .connected = lgController.connectionState { return true }
        } else if tvProtocol == "roku" {
            if case .connected = rokuController.connectionState { return true }
        } else if tvProtocol == "sony" {
            if case .connected = sonyController.connectionState { return true }
        } else if tvProtocol == "vizio" {
            if case .connected = vizioController.connectionState { return true }
        } else if tvProtocol == "panasonic" {
            if case .connected = panasonicController.connectionState { return true }
        }
        return false
    }

    var body: some View {
        NavigationView {
            Group {
                if tvProtocol == "androidtv" || tvProtocol == "philips" {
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
            .onChange(of: isConnected) { _, connected in
                if connected && tvProtocol == "sony" { loadApps() }
            }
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
            .onChange(of: sonyController.installedApps) { _, _ in
                if tvProtocol == "sony" {
                    self.apps = sonyController.installedApps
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
        Task {
            if tvProtocol == "sony" {
                await sonyController.fetchApps()
                await MainActor.run { self.errorMessage = sonyController.appListError }
                await MainActor.run {
                    self.apps = sonyController.installedApps
                    self.isLoading = false
                }
            } else if tvProtocol == "vizio" {
                let vizioApps = allApps.filter { VizioAppCatalog.mapAppId($0.appId) != nil }
                await MainActor.run {
                    self.apps = vizioApps
                    self.isLoading = false
                }
            } else if tvProtocol == "panasonic" {
                let panasonicApps = allApps.filter { PanasonicAppCatalog.mapAppId($0.appId) != nil }
                await MainActor.run {
                    self.apps = panasonicApps
                    self.isLoading = false
                }
            } else if tvProtocol == "lg" {
                await MainActor.run {
                    self.filterInstalledApps()
                    self.isLoading = false
                }
            } else if tvProtocol == "roku" {
                await MainActor.run {
                    self.filterRokuApps()
                    self.isLoading = false
                }
            } else {
                await MainActor.run {
                    self.apps = allApps
                    self.isLoading = false
                }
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
        let success: Bool
        if tvProtocol == "samsung" {
            let protocolKey = "samsung"
            guard let appId = app.protocolIds[protocolKey] else {
                alertMessage = localization.localized("channels_app_launch_failed")
                return
            }
            success = await samsungController.launchApp(appId: appId)
        } else if tvProtocol == "lg" {
            guard let appId = app.protocolIds["lgwebos"] else {
                alertMessage = localization.localized("channels_app_launch_failed")
                return
            }
            success = await lgController.launchApp(appId: appId)
        } else if tvProtocol == "roku" {
            guard let appId = app.protocolIds["roku"] else {
                alertMessage = localization.localized("channels_app_launch_failed")
                return
            }
            success = await rokuController.launchApp(appId: appId)
        } else if tvProtocol == "sony" {
            guard let uri = sonyController.appUri(for: app) else {
                alertMessage = localization.localized("channels_app_launch_failed")
                return
            }
            success = await sonyController.launchApp(uri: uri)
        } else if tvProtocol == "vizio" {
            success = await vizioController.launchApp(appId: app.appId)
        } else if tvProtocol == "panasonic" {
            success = await panasonicController.launchApp(appId: app.appId)
        } else {
            success = false
        }

        if success {
            alertMessage = localization.localized("channels_app_launch_success")
            ConnectionLogStore.shared.addLog("Apps: Successfully sent launch command for app \(app.name)")
        } else {
            alertMessage = localization.localized("channels_app_launch_failed")
            ConnectionLogStore.shared.addLog("Apps: Failed to launch app \(app.name)")
        }
    }
}
#endif
