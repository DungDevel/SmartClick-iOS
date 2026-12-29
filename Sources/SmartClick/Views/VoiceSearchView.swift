#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct VoiceSearchView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(spacing: 30) {
            HStack {
                Spacer()
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
            }
            .padding()

            Spacer()

            Image(systemName: "mic.slash.fill")
                .font(.system(size: 64))
                .foregroundColor(.orange)

            Text(localization.localized("voice_search"))
                .font(.title2.bold())

            Text(localization.localized("feature_coming_soon_no_args"))
                .font(.headline)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.2))
                .foregroundColor(.orange)
                .cornerRadius(8)

            Text(localization.localized("voice_not_supported"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle(localization.localized("voice_search"))
    }
}
#endif
