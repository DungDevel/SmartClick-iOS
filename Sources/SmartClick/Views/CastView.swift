#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct CastView: View {
    @ObservedObject var localization = LocalizationManager.shared

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "tv.badge.wifi.slash")
                    .font(.system(size: 64))
                    .foregroundColor(.orange)

                Text(localization.localized("cast_title"))
                    .font(.title2.bold())

                Text(localization.localized("feature_coming_soon_no_args"))
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(8)

                Text(localization.localized("cast_desc"))
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()
            }
            .navigationTitle(localization.localized("tab_cast"))
        }
    }
}
#endif
