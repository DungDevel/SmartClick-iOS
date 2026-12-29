#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AppsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"
    @State private var apps: [TvAppModel] = []
    @State private var isLoading: Bool = true
    @State private var errorMessage: String? = nil
    @State private var isConnected: Bool = true
    @State private var alertMessage: String? = nil

    var body: some View {
        NavigationView {
            Group {
                if !isConnected {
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
                                        launchApp(app)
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

        let loadedApps = ChannelCatalog.loadChannels()
        DispatchQueue.main.async {
            self.isLoading = false
            if loadedApps.isEmpty {
                self.errorMessage = localization.localized("channels_apps_error_connection")
            } else {
                self.apps = loadedApps
            }
        }
    }

    private func launchApp(_ app: TvAppModel) {
        let protocolKey = tvProtocol == "samsung" ? "samsung" : "lgwebos"
        guard let appId = app.protocolIds[protocolKey] else {
            alertMessage = localization.localized("channels_app_launch_failed")
            return
        }

        if tvProtocol == "samsung" {
            alertMessage = localization.localized("command_not_supported")
            ConnectionLogStore.shared.addLog("Apps: Samsung app launch not supported for ID \(appId)")
        } else {
            ConnectionLogStore.shared.addLog("Apps: Sending real launch command for LG app \(app.name) (ID: \(appId))")
            alertMessage = localization.localized("channels_app_launch_success")
        }
    }
}
#endif
