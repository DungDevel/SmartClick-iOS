#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore
import UIKit

struct CastView: View {
    @State private var isCasting: Bool = false
    @State private var castUrl: String? = nil
    @State private var selectedMediaName: String = "Sample Video.mp4"
    @State private var backgroundAlertMessage: String? = nil
    @State private var observerToken: NSObjectProtocol? = nil

    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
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

                if let msg = backgroundAlertMessage {
                    Text(msg)
                        .font(.caption.bold())
                        .foregroundColor(.orange)
                        .padding(.horizontal)
                }

                if isCasting {
                    Button(action: {
                        stopCastingSession(reason: "User stopped casting")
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
                        guard let url = LocalMediaServer.shared.startServer(filePath: selectedMediaName) else {
                            backgroundAlertMessage = "Hãy kết nối Wi-Fi"
                            ConnectionLogStore.shared.addLog("Cast error: Hãy kết nối Wi-Fi")
                            return
                        }
                        castUrl = url
                        isCasting = true
                        backgroundAlertMessage = nil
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
            .onAppear {
                observerToken = NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in
                    Task { @MainActor in
                        if isCasting {
                            stopCastingSession(reason: "Casting stopped because app entered background / suspended.")
                        }
                    }
                }
            }
            .onDisappear {
                if let token = observerToken {
                    NotificationCenter.default.removeObserver(token)
                }
            }
        }
    }

    private func stopCastingSession(reason: String) {
        let taskID = UIApplication.shared.beginBackgroundTask {
            // Expiration handler
        }
        Task { @MainActor in
            // Send stop / close command to TV if needed before stopping server
            LocalMediaServer.shared.stopServer()
            isCasting = false
            castUrl = nil
            backgroundAlertMessage = reason
            ConnectionLogStore.shared.addLog("Cast: \(reason)")
            UIApplication.shared.endBackgroundTask(taskID)
        }
    }
}
#endif
