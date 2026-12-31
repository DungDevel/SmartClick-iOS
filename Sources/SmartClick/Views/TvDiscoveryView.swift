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
        async let samsung = probeSamsung(ip: ip)
        async let roku = probeRoku(ip: ip)
        async let sony = probeSony(ip: ip)
        async let vizio = probeVizio(ip: ip)
        async let androidTv = probeAndroidTv(ip: ip)
        async let panasonic = probePanasonic(ip: ip)
        async let philips = probePhilips(ip: ip)
        async let lg = probeLg(ip: ip)

        let results = await [samsung, roku, sony, vizio, androidTv, panasonic, philips, lg].compactMap { $0 }
        return TvDiscoveryEngine.selectBestTv(from: results)
    }

    private func probeSamsung(ip: String) async -> DiscoveredTv? {
        guard let url = URL(string: "http://\(ip):8001/api/v2/") else { return nil }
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
        return nil
    }

    private func probeRoku(ip: String) async -> DiscoveredTv? {
        guard let url = RokuUrlBuilder.deviceInfoUrl(ip: ip) else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.0
        if let (data, resp) = try? await URLSession.shared.data(for: req),
           let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode) {
            let xml = String(data: data, encoding: .utf8) ?? ""
            let devName = RokuXmlParser.parseDeviceInfoName(xml) ?? "Roku TV"
            return DiscoveredTv(name: devName, brand: "Roku", protocolType: "roku", ip: ip)
        }
        return nil
    }

    private func probeSony(ip: String) async -> DiscoveredTv? {
        guard let url = URL(string: "http://\(ip)/sony/system") else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 1.0
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = [
            "method": "getInterfaceInformation",
            "id": 33,
            "params": [],
            "version": "1.0"
        ]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        if let (data, resp) = try? await URLSession.shared.data(for: req),
           let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode) {
            let info = TvDiscoveryEngine.parseSonySystemResponse(data)
            if info.isTv {
                return DiscoveredTv(name: info.modelName, brand: "Sony", protocolType: "sony", ip: ip)
            }
        }
        return nil
    }

    private func probeVizio(ip: String) async -> DiscoveredTv? {
        let isOpen = await checkPortOpen(ip: ip, port: 7345, timeout: 1.0)
        if isOpen {
            return DiscoveredTv(name: "Vizio TV (?)", brand: "Vizio", protocolType: "vizio", ip: ip)
        }
        return nil
    }

    private func probeAndroidTv(ip: String) async -> DiscoveredTv? {
        let isOpen = await checkPortOpen(ip: ip, port: 6466, timeout: 1.0)
        if isOpen {
            return DiscoveredTv(name: "Android TV (?)", brand: "Android TV", protocolType: "androidtv", ip: ip)
        }
        return nil
    }

    private func probePanasonic(ip: String) async -> DiscoveredTv? {
        guard let url = URL(string: "http://\(ip):55000/nrc/sdd_0.xml") else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.0
        if let (data, resp) = try? await URLSession.shared.data(for: req),
           let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode),
           let xmlString = String(data: data, encoding: .utf8) {
            let tvType = PanasonicDiscovery.parseSddXml(xmlString)
            if tvType == .unencrypted {
                return DiscoveredTv(name: "Panasonic TV", brand: "Panasonic", protocolType: "panasonic", ip: ip)
            }
        }
        return nil
    }

    private func probePhilips(ip: String) async -> DiscoveredTv? {
        guard let url = PhilipsMessageBuilder.systemUrl(ip: ip) else { return nil }
        var req = URLRequest(url: url)
        req.timeoutInterval = 1.0
        if let (data, resp) = try? await URLSession.shared.data(for: req),
           let httpResp = resp as? HTTPURLResponse, (200...299).contains(httpResp.statusCode) {
            if let info = PhilipsDiscovery.parseSystemResponse(data) {
                return DiscoveredTv(name: info.name, brand: "Philips", protocolType: "philips", ip: ip)
            }
        }
        return nil
    }

    private func probeLg(ip: String) async -> DiscoveredTv? {
        let isOpen = await checkPortOpen(ip: ip, port: 3001, timeout: 1.0)
        if isOpen {
            return DiscoveredTv(name: "LG TV (?)", brand: "LG", protocolType: "lg", ip: ip)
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
