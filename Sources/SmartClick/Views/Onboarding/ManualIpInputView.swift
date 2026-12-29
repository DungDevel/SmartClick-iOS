#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ManualIpInputView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Binding var ipAddress: String
    @Binding var selectedBrand: String
    var onFinish: () -> Void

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
                .keyboardType(.decimalPad)
                .padding(.horizontal, 32)

            Spacer()

            Button(action: {
                let store = TvDeviceStore.shared
                let newDevice = SavedTvDevice(name: "\(selectedBrand.uppercased()) TV", ipAddress: ipAddress, protocolType: selectedBrand, isActive: true)
                try? store.addDevice(newDevice)
                UserDefaults.standard.set(selectedBrand, forKey: "tvProtocol")
                onFinish()
            }) {
                Text(localization.localized("get_started"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundColor(.white)
                    .cornerRadius(14)
                    .padding(.horizontal, 24)
            }
            .padding(.bottom, 30)
        }
    }
}
#endif
