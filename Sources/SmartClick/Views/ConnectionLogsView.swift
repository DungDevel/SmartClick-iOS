#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ConnectionLogsView: View {
    @State private var logs: [ConnectionLogEntry] = ConnectionLogStore.shared.getLogs()

    var body: some View {
        List {
            Section {
                HStack(spacing: 20) {
                    Button(action: {
                        let text = logs.map { "[\(formatDate($0.timestamp))] \($0.message)" }.joined(separator: "\n")
                        UIPasteboard.general.string = text
                    }) {
                        Label("Copy Logs", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.borderedProminent)

                    Button(role: .destructive, action: {
                        ConnectionLogStore.shared.clearLogs()
                        logs = ConnectionLogStore.shared.getLogs()
                    }) {
                        Label("Clear Logs", systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 4)
            }

            Section(header: Text("Activity Logs (No tokens recorded)")) {
                if logs.isEmpty {
                    Text("No connection logs yet.")
                        .foregroundColor(.secondary)
                } else {
                    ForEach(logs.reversed()) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(formatDate(entry.timestamp))
                                .font(.caption2)
                                .foregroundColor(.secondary)
                            Text(entry.message)
                                .font(.system(.caption, design: .monospaced))
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("Connection Logs")
        .onAppear {
            logs = ConnectionLogStore.shared.getLogs()
        }
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        return formatter.string(from: date)
    }
}
#endif
