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
    @State private var tvNameInput: String = ""

    private var isValidInput: Bool {
        let trimmedIp = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard TvIpValidator.isValidLocalIp(trimmedIp) else { return false }
        if selectedBrand == "sony" {
            let trimmedPsk = pskKey.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedPsk.isEmpty { return false }
        }
        return true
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

            TextField(localization.localized("tv_name_hint"), text: $tvNameInput)
                .textFieldStyle(RoundedBorderTextFieldStyle())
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

            if selectedBrand == "vizio" {
NavigationLink(destination: VizioPairingView(initialIp: ipAddress, onPaired: onFinish)) {
    Text(localization.localized("pair_button")).font(.headline).frame(maxWidth: .infinity).padding()
        .background(TvIpValidator.isValidLocalIp(ipAddress) ? Color.accentColor : Color.gray)
        .foregroundColor(.white).cornerRadius(10)
}
.disabled(!TvIpValidator.isValidLocalIp(ipAddress))
.padding(.horizontal)
.padding(.bottom, 30)
            } else if selectedBrand == "androidtv" {
                NavigationLink(destination: AndroidTvPairingView(initialIp: ipAddress, onPaired: onFinish)) {
                    Text(localization.localized("pair_button"))
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(TvIpValidator.isValidLocalIp(ipAddress) ? Color.accentColor : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                        .padding(.horizontal, 24)
                }
                .disabled(!TvIpValidator.isValidLocalIp(ipAddress))
                .padding(.bottom, 30)
            } else {
                Button(action: {
                    ipAddress = ipAddress.trimmingCharacters(in: .whitespacesAndNewlines)
                    let store = TvDeviceStore.shared
                    let trimmedName = tvNameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    let finalName = trimmedName.isEmpty ? "\(selectedBrand.uppercased()) TV" : trimmedName
                    let newDevice = SavedTvDevice(name: finalName, ipAddress: ipAddress, protocolType: selectedBrand, isActive: true)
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
                        .background(isValidInput ? Color.accentColor : Color.gray)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                        .padding(.horizontal, 24)
                }
                .disabled(!isValidInput)
                .padding(.bottom, 30)
            }
        }
    }
}
#endif
