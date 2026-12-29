#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ConnectionLogsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @State private var logs: [ConnectionLogEntry] = ConnectionLogStore.shared.getLogs()

    var body: some View {
        List {
            Section {
                HStack(spacing: 20) {
                    Button(action: {
                        let text = logs.map { "[\(formatDate($0.timestamp))] \($0.message)" }.joined(separator: "\n")
                        UIPasteboard.general.string = text
                    }) {
                        Label(localization.localized("copy_logs"), systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.borderedProminent)

                    Button(role: .destructive, action: {
                        ConnectionLogStore.shared.clearLogs()
                        logs = ConnectionLogStore.shared.getLogs()
                    }) {
                        Label(localization.localized("clear_logs"), systemImage: "trash")
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.vertical, 4)
            }

            Section(header: Text(localization.localized("activity_logs"))) {
                if logs.isEmpty {
                    Text(localization.localized("no_connection_logs"))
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
        .navigationTitle(localization.localized("connection_logs_title"))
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
