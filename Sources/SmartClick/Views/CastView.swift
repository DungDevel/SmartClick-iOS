#if canImport(SwiftUI)
import SwiftUI

struct CastView: View {
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "tv.badge.wifi")
                    .font(.system(size: 64))
                    .foregroundColor(.accentColor)
                Text("Cast")
                    .font(.title2.bold())
                Text("Select photos or videos to cast to your TV")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                Button(action: {}) {
                    Label("Choose Media", systemImage: "photo.on.rectangle")
                        .font(.headline)
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                        .padding(.horizontal, 40)
                }
                Spacer()
            }
            .navigationTitle("Cast")
        }
    }
}
#endif
