#if canImport(SwiftUI)
import SwiftUI

struct CastView: View {
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: "tv.badge.wifi.slash")
                    .font(.system(size: 64))
                    .foregroundColor(.orange)

                Text("Cast Media")
                    .font(.title2.bold())

                Text("Sắp hỗ trợ")
                    .font(.headline)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(8)

                Text("Casting photos and videos to your Smart TV will be available in an upcoming update.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Spacer()
            }
            .navigationTitle("Cast")
        }
    }
}
#endif
