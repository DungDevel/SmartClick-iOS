#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct CastView: View {
    @State private var isCasting: Bool = false
    @State private var castUrl: String? = nil
    @State private var selectedMediaName: String = "Sample Video.mp4"

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                // Ad Banner / Native Ad placeholder as per Figma notes
                HStack {
                    Image(systemName: "megaphone.fill")
                        .foregroundColor(.accentColor)
                    Text("Ad Banner / Native Ad (Cast Screen)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("Ad")
                        .font(.caption2)
                        .padding(4)
                        .background(Color.secondary.opacity(0.2))
                        .cornerRadius(4)
                }
                .padding()
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer()

                Image(systemName: isCasting ? "tv.badge.wifi.fill" : "tv.badge.wifi")
                    .font(.system(size: 64))
                    .foregroundColor(isCasting ? .green : .accentColor)

                Text(isCasting ? "Casting Media..." : "Cast Photos & Videos")
                    .font(.title2.bold())

                Text(isCasting ? "Streaming: \(selectedMediaName)\nURL: \(castUrl ?? "")" : "Select photos or videos from your library to cast directly to your Smart TV.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                if isCasting {
                    Button(action: {
                        LocalMediaServer.shared.stopServer()
                        isCasting = false
                        castUrl = nil
                        ConnectionLogStore.shared.addLog("Cast: Stopped casting session")
                    }) {
                        Label("Stop Casting", systemImage: "stop.fill")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.red)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                            .padding(.horizontal, 40)
                    }
                } else {
                    Button(action: {
                        let url = LocalMediaServer.shared.startServer(filePath: selectedMediaName)
                        castUrl = url
                        isCasting = true
                        ConnectionLogStore.shared.addLog("Cast: Started casting media with secure random token URL")
                    }) {
                        Label("Select & Cast Media", systemImage: "play.circle.fill")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.accentColor)
                            .foregroundColor(.white)
                            .cornerRadius(14)
                            .padding(.horizontal, 40)
                    }
                }

                Spacer()
            }
            .navigationTitle("Cast")
        }
    }
}
#endif
