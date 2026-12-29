#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct WelcomeView: View {
    @ObservedObject var localization = LocalizationManager.shared
    var onNext: () -> Void

    var body: some View {
        VStack(spacing: 30) {
            Spacer()
            Image(systemName: "tv.fill")
                .font(.system(size: 80))
                .foregroundColor(.accentColor)
            Text(localization.localized("universal_remote_subtitle"))
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text(localization.localized("control_tv_desc"))
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Spacer()
            Button(action: onNext) {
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
