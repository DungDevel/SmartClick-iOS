#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ManualIpInputView: View {
    @Binding var ipAddress: String
    @Binding var selectedBrand: String
    var onFinish: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "wifi")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            Text("Connect Your TV")
                .font(.title.bold())
            Text("Enter your Smart TV's IP address on the local network")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            TextField("e.g. 192.168.1.50", text: $ipAddress)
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
                Text("Start Using SmartClick")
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
