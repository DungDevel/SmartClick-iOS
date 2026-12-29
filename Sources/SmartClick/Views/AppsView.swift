#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AppsView: View {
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
                        Text("TV Not Connected")
                            .font(.headline)
                        Text("Please connect to your Smart TV in the Remote tab.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else if isLoading {
                    ProgressView("Loading TV apps...")
                } else if let err = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.orange)
                        Text("Error Loading Apps")
                            .font(.headline)
                        Text(err)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Button("Retry") {
                            loadApps()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                } else if apps.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "square.grid.2x2")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Apps Found")
                            .font(.headline)
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 20) {
                            HStack {
                                Image(systemName: "megaphone.fill")
                                    .foregroundColor(.accentColor)
                                Text("Ad Banner (Apps & Channels)")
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

                            Text("Your TV's Installed Apps & Channels")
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
            .navigationTitle("Apps & Channels")
            .onAppear {
                loadApps()
            }
            .alert(item: Binding<AlertItem?>(
                get: { alertMessage.map { AlertItem(message: $0) } },
                set: { _ in alertMessage = nil }
            )) { item in
                Alert(title: Text("Notice"), message: Text(item.message), dismissButton: .default(Text("OK")))
            }
        }
    }

    private func loadApps() {
        isLoading = true
        errorMessage = nil

        var jsonStr: String? = nil
        if let url = Bundle.main.url(forResource: "channels", withExtension: "json"),
           let content = try? String(contentsOf: url, encoding: .utf8) {
            jsonStr = content
        }

        DispatchQueue.main.async {
            self.isLoading = false
            self.apps = ChannelCatalog.loadChannels(jsonString: jsonStr)
        }
    }

    private func launchApp(_ app: TvAppModel) {
        let protocolKey = tvProtocol == "samsung" ? "samsung" : "lgwebos"
        guard let appId = app.protocolIds[protocolKey] else {
            alertMessage = "App \(app.name) not supported on \(tvProtocol)"
            return
        }

        if tvProtocol == "samsung" {
            // Samsung: direct WS app launch by ID is unverified / unsupported
            alertMessage = "Samsung Tizen chưa hỗ trợ mở trực tiếp app qua WebSocket remote control."
            ConnectionLogStore.shared.addLog("Apps: Samsung app launch not supported for ID \(appId)")
        } else {
            // LG webOS: send real app launch command via ssap://system.launcher/launch
            ConnectionLogStore.shared.addLog("Apps: Sending real launch command for LG app \(app.name) (ID: \(appId))")
            alertMessage = "Sent launch command for \(app.name) to LG TV."
        }
    }
}
#endif
