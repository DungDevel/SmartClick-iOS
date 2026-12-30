#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct TvChannelsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @ObservedObject private var channelStore = TvChannelStore.shared

    @State private var newName: String = ""
    @State private var newNumberStr: String = ""
    @State private var editingChannel: TvChannel? = nil
    @State private var editName: String = ""
    @State private var editNumberStr: String = ""
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""

    var body: some View {
        Form {
            Section(header: Text(localization.localized("add_channel"))) {
                TextField(localization.localized("channel_name"), text: $newName)
                TextField(localization.localized("channel_number"), text: $newNumberStr)
                    .keyboardType(.numberPad)
                Button(localization.localized("add_channel")) {
                    let trimmedName = newName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedName.isEmpty, let num = Int(newNumberStr), num >= 1, num <= 9999 else {
                        alertMessage = localization.localized("invalid_channel_input")
                        showAlert = true
                        return
                    }
                    channelStore.addChannel(name: trimmedName, number: num)
                    newName = ""
                    newNumberStr = ""
                }
                .buttonStyle(.borderedProminent)
            }

            Section(header: Text(localization.localized("my_tv_channels"))) {
                if channelStore.channels.isEmpty {
                    Text(localization.localized("no_saved_channels"))
                        .foregroundColor(.secondary)
                } else {
                    ForEach(channelStore.channels) { channel in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(channel.name)
                                    .fontWeight(.semibold)
                                Text("\(localization.localized("channel_number")): \(channel.number)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                            Button(action: {
                                editingChannel = channel
                                editName = channel.name
                                editNumberStr = String(channel.number)
                            }) {
                                Image(systemName: "pencil.circle")
                                    .font(.title2)
                            }
                        }
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            let ch = channelStore.channels[index]
                            channelStore.removeChannel(id: ch.id)
                        }
                    }
                }
            }
        }
        .navigationTitle(localization.localized("my_tv_channels"))
        .sheet(item: $editingChannel) { channel in
            VStack(spacing: 20) {
                Text(localization.localized("config"))
                    .font(.title3.bold())
                TextField(localization.localized("channel_name"), text: $editName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .padding(.horizontal)
                TextField(localization.localized("channel_number"), text: $editNumberStr)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .keyboardType(.numberPad)
                    .padding(.horizontal)

                Button(localization.localized("ok_btn")) {
                    let trimmedName = editName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmedName.isEmpty, let num = Int(editNumberStr), num >= 1, num <= 9999 else {
                        alertMessage = localization.localized("invalid_channel_input")
                        showAlert = true
                        return
                    }
                    channelStore.updateChannel(id: channel.id, name: trimmedName, number: num)
                    editingChannel = nil
                }
                .buttonStyle(.borderedProminent)

                Button(localization.localized("cancel")) {
                    editingChannel = nil
                }
                .foregroundColor(.secondary)
            }
            .padding()
        }
        .alert(isPresented: $showAlert) {
            Alert(title: Text(localization.localized("notice")), message: Text(alertMessage), dismissButton: .default(Text(localization.localized("ok_btn"))))
        }
    }
}
#endif
