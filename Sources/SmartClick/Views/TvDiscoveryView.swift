#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore
#if canImport(Network)
import Network
#endif

struct TvDiscoveryView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var selectedIp: String
    @Binding var selectedProtocol: String
    @Environment(\.presentationMode) var presentationMode

    @State private var isScanning: Bool = true
    @State private var discoveredTvs: [DiscoveredTv] = []
    @State private var hasNoWifi: Bool = false
    @State private var scanTask: Task<Void, Never>? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                if hasNoWifi {
                    Spacer()
                    Image(systemName: "wifi.slash")
                        .font(.system(size: 64))
                        .foregroundColor(.orange)
                    Text(localization.localized("wifi_off_title"))
                        .font(.title2.bold())
                    Text(localization.localized("wifi_off_message"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Spacer()
                } else if isScanning {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.5)
                    Text(localization.localized("scanning_network"))
                        .font(.headline)
                        .padding(.top, 16)
                    Text(localization.localized("searching_nearby_tvs"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                } else if discoveredTvs.isEmpty {
                    Spacer()
                    Image(systemName: "tv.slash")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)
                    Text(localization.localized("not_found_title"))
                        .font(.title2.bold())
                    Text(localization.localized("tv_not_found_try_manually"))
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                    Button(localization.localized("try_again")) {
                        startScanning()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top, 10)
                    Spacer()
                } else {
                    List(discoveredTvs) { tv in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tv.name)
                                    .font(.headline)
                                Text("\(tv.brand) · \(tv.ip)")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button(localization.localized("select")) {
                                selectedIp = tv.ip
                                selectedProtocol = tv.protocolType
                                presentationMode.wrappedValue.dismiss()
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                }

                HStack(spacing: 16) {
                    Button(localization.localized("cancel")) {
                        scanTask?.cancel()
                        presentationMode.wrappedValue.dismiss()
                    }
                    .buttonStyle(.bordered)

                    if !isScanning && !hasNoWifi {
                        Button(localization.localized("try_again")) {
                            startScanning()
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding()
            }
            .navigationTitle(localization.localized("scanning_for_devices"))
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                startScanning()
            }
            .onDisappear {
                scanTask?.cancel()
            }
        }
    }

    private func startScanning() {
        scanTask?.cancel()
        isScanning = true
        discoveredTvs = []
        hasNoWifi = false

        guard let localIp = TvDiscoveryEngine.getEn0IpAddress() else {
            hasNoWifi = true
            isScanning = false
            ConnectionLogStore.shared.addLog("Discovery: No Wi-Fi or local network interface found.")
            return
        }

        let ips = TvDiscoveryEngine.generateSubnetIps(from: localIp)
        ConnectionLogStore.shared.addLog("Discovery: Starting unicast scan on subnet from \(localIp)...")

        scanTask = Task {
            var found: [DiscoveredTv] = []
            let batchSize = 32

            for chunk in ips.chunked(into: batchSize) {
                if Task.isCancelled { break }
                await withTaskGroup(of: DiscoveredTv?.self) { group in
                    for ip in chunk {
                        if Task.isCancelled { break }
                        group.addTask {
                            return await probeTv(ip: ip)
                        }
                    }
                    for await result in group {
                        if let tv = result {
                            found.append(tv)
                        }
                    }
                }
            }

            await MainActor.run {
                self.discoveredTvs = found
                self.isScanning = false
                ConnectionLogStore.shared.addLog("Discovery: Completed scan. Found \(found.count) TVs.")
            }
        }
    }

    private func probeTv(ip: String) async -> DiscoveredTv? {
        // 1. Check Samsung (http://ip:8001/api/v2/)
        if let url = URL(string: "http://\(ip):8001/api/v2/") {
            var req = URLRequest(url: url)
            req.timeoutInterval = 1.0
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode) {
                var devName = "Samsung TV"
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let device = json["device"] as? [String: Any],
                   let model = device["modelName"] as? String {
                    devName = model
                }
                return DiscoveredTv(name: devName, brand: "Samsung", protocolType: "samsung", ip: ip)
            }
        }

        // 2. Check Roku (http://ip:8060/query/device-info)
        if let url = RokuUrlBuilder.deviceInfoUrl(ip: ip) {
            var req = URLRequest(url: url)
            req.timeoutInterval = 1.0
            if let (data, resp) = try? await URLSession.shared.data(for: req),
               let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode) {
                let xml = String(data: data, encoding: .utf8) ?? ""
                let devName = RokuXmlParser.parseDeviceInfoName(xml) ?? "Roku TV"
                return DiscoveredTv(name: devName, brand: "Roku", protocolType: "roku", ip: ip)
            }
        }

        // 3. Check LG via port 3001 ("có thể là LG")
        let isLgPortOpen = await checkPortOpen(ip: ip, port: 3001, timeout: 1.0)
        if isLgPortOpen {
            return DiscoveredTv(name: "LG TV (có thể là LG)", brand: "LG", protocolType: "lg", ip: ip)
        }

        return nil
    }

    private func checkPortOpen(ip: String, port: UInt16, timeout: TimeInterval) async -> Bool {
        #if canImport(Network)
        return await withCheckedContinuation { continuation in
            let host = NWEndpoint.Host(ip)
            let portVal = NWEndpoint.Port(rawValue: port)!
            let connection = NWConnection(host: host, port: portVal, using: .tcp)

            final class StateBox: @unchecked Sendable {
                var resumed = false
                let lock = NSLock()
            }
            let box = StateBox()

            @Sendable func resume(result: Bool) {
                box.lock.lock()
                defer { box.lock.unlock() }
                if !box.resumed {
                    box.resumed = true
                    connection.cancel()
                    continuation.resume(returning: result)
                }
            }

            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    resume(result: true)
                case .failed, .cancelled:
                    resume(result: false)
                default:
                    break
                }
            }

            connection.start(queue: DispatchQueue.global())

            DispatchQueue.global().asyncAfter(deadline: .now() + timeout) {
                resume(result: false)
            }
        }
        #else
        return false
        #endif
    }
}

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map {
            Array(self[$0 ..< Swift.min($0 + size, count)])
        }
    }
}
#endif
