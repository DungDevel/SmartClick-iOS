#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ManualIpInputView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var ipAddress: String
    @Binding var selectedBrand: String
    var onFinish: () -> Void

    @State private var showDiscovery: Bool = false
    @State private var pskKey: String = ""

    private var isValidIp: Bool {
        let trimmed = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        let parts = trimmed.split(separator: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard let num = Int(part), num >= 0 && num <= 255 else { return false }
            return true
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "wifi")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            Text(localization.localized("connect_tv"))
                .font(.title.bold())
            Text(localization.localized("manual_ip_title"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            TextField(localization.localized("manual_ip_hint"), text: $ipAddress)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .keyboardType(.numbersAndPunctuation)
                .padding(.horizontal, 32)

            if selectedBrand == "sony" {
                SecureField(localization.localized("psk_hint"), text: $pskKey)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal, 32)
            }

            Button(action: { showDiscovery = true }) {
                HStack {
                    Image(systemName: "magnifyingglass")
                    Text(localization.localized("scanning_network"))
                }
                .font(.subheadline.bold())
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.secondary.opacity(0.15))
                .cornerRadius(10)
            }
            .sheet(isPresented: $showDiscovery) {
                TvDiscoveryView(selectedIp: $ipAddress, selectedProtocol: $selectedBrand)
            }

            Spacer()

            Button(action: {
                let store = TvDeviceStore.shared
                let newDevice = SavedTvDevice(name: "\(selectedBrand.uppercased()) TV", ipAddress: ipAddress, protocolType: selectedBrand, isActive: true)
                try? store.addDevice(newDevice)
                if selectedBrand == "sony" && !pskKey.isEmpty {
                    KeychainHelper.shared.save(key: "sony_psk_\(ipAddress)", value: pskKey)
                }
                UserDefaults.standard.set(selectedBrand, forKey: "tvProtocol")
                onFinish()
            }) {
                Text(localization.localized("get_started"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isValidIp ? Color.accentColor : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .padding(.horizontal, 24)
            }
            .disabled(!isValidIp)
            .padding(.bottom, 30)
        }
    }
}
#endif
