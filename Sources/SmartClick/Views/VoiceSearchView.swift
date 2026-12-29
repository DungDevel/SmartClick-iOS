#if canImport(SwiftUI)
import SwiftUI

struct VoiceSearchView: View {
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

            Text("Voice Search")
                .font(.title2.bold())

            Text("Sắp hỗ trợ")
                .font(.headline)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.orange.opacity(0.2))
                .foregroundColor(.orange)
                .cornerRadius(8)

            Text("Voice control and intent parsing will be available in an upcoming update.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()
        }
        .navigationTitle("Voice Search")
    }
}
#endif
