#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct AlertItem: Identifiable {
    let id = UUID()
    let message: String
}

struct SettingsView: View {
    @ObservedObject var localization = LocalizationManager.shared
    @ObservedObject private var deviceStore = TvDeviceStore.shared
    @AppStorage("appTheme") private var appTheme: String = {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "appTheme") == nil {
            if defaults.bool(forKey: "isDarkMode") {
                return "dark"
            } else {
                return "system"
            }
        }
        return defaults.string(forKey: "appTheme") ?? "system"
    }()
    @AppStorage("isLoggedIn") private var isLoggedIn: Bool = true
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"
    @AppStorage("isHapticEnabled") private var isHapticEnabled: Bool = true

    @State private var showPaywall: Bool = false
    @State private var showAddTvSheet: Bool = false
    @State private var newTvName: String = ""
    @State private var newTvIp: String = ""
    @State private var newTvProtocol: String = "samsung"
    @State private var alertMessage: String? = nil

    @State private var renamingDevice: SavedTvDevice? = nil
    @State private var renameText: String = ""
    @State private var showRenameAlert: Bool = false
    @State private var showDiscovery: Bool = false
    @State private var newTvPsk: String = ""

    var body: some View {
        NavigationView {
            List {
                Section(header: Text(localization.localized("language"))) {
                    Picker(localization.localized("language"), selection: $localization.currentLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.displayName).tag(lang)
                        }
                    }
                }

                Section(header: HStack {
                    Text(localization.localized("saved_tvs"))
                    Spacer()
                    Button(action: {
                        if !deviceStore.isPremium && deviceStore.devices.count >= 1 {
                            showPaywall = true
                        } else {
                            showAddTvSheet = true
                        }
                    }) {
                        Image(systemName: "plus.circle.fill")
                    }
                }) {
                    if deviceStore.devices.isEmpty {
                        Text(localization.localized("no_saved_tv"))
                            .foregroundColor(.secondary)
                    } else {
                        ForEach(deviceStore.devices) { device in
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(device.name)
                                        .fontWeight(.semibold)
                                    Text("\(device.protocolType.uppercased()) · \(device.ipAddress)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Button(action: {
                                    deviceStore.activateDevice(id: device.id)
                                    tvProtocol = device.protocolType
                                }) {
                                    Image(systemName: device.isActive ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(device.isActive ? .accentColor : .secondary)
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    renamingDevice = device
                                    renameText = device.name
                                    showRenameAlert = true
                                } label: {
                                    Label(localization.localized("config"), systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    if device.protocolType == "samsung" {
                                        KeychainHelper.shared.delete(key: "samsung_token")
                                        KeychainHelper.shared.delete(key: "samsung_cert_sha256")
                                    } else if device.protocolType == "lg" {
                                        KeychainHelper.shared.delete(key: "lg_client_key")
                                        KeychainHelper.shared.delete(key: "lg_cert_sha256")
                                    } else if device.protocolType == "sony" {
                                        KeychainHelper.shared.delete(key: "sony_psk_\(device.ipAddress)")
                                    } else if device.protocolType == "vizio" {
                                        KeychainHelper.shared.delete(key: "vizio_auth_token_\(device.ipAddress)")
                                        UserDefaults.standard.removeObject(forKey: "vizio_cert_sha256_\(device.ipAddress)")
                                    } else if device.protocolType == "androidtv" {
                                        KeychainHelper.shared.delete(key: "androidtv_cert_sha256_\(device.ipAddress)")
                                        KeychainHelper.shared.delete(key: "androidtv_cert_sha256")
                                    } else if device.protocolType == "panasonic" {
                                        KeychainHelper.shared.delete(key: "panasonic_psk_\(device.ipAddress)")
                                    } else if device.protocolType == "philips" {
                                        // no credentials
                                    }
                                    _ = try? deviceStore.removeDevice(id: device.id)
                                    if let newActive = deviceStore.devices.first(where: { $0.isActive }) ?? deviceStore.devices.first {
                                        tvProtocol = newActive.protocolType
                                    }
                                } label: {
                                    Label(localization.localized("remove"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section(header: Text(localization.localized("my_tv_channels"))) {
                    NavigationLink(destination: TvChannelsView()) {
                        Label(localization.localized("my_tv_channels"), systemImage: "tv")
                    }
                }

                Section(header: Text(localization.localized("android_tv_pairing_title"))) {
                    NavigationLink(destination: AndroidTvPairingView()) {
                        Label(localization.localized("android_tv_pairing_title"), systemImage: "tv.badge.wifi")
                    }
                }
                Section(header: Text(localization.localized("vizio_pairing_title"))) {
                    NavigationLink(destination: VizioPairingView()) {
                        Label(localization.localized("vizio_pairing_title"), systemImage: "tv.badge.wifi")
                    }
                }
                Section(header: Text(localization.localized("connection_logs"))) {
                    NavigationLink(destination: ConnectionLogsView()) {
                        Label(localization.localized("connection_logs"), systemImage: "list.bullet.rectangle")
                    }
                }

                if !deviceStore.isPremium {
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(localization.localized("upgrade_to_premium") + " ⭐")
                                .font(.headline)
                            Text(localization.localized("premium_required"))
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Button(action: { showPaywall = true }) {
                                Text(localization.localized("update_now"))
                                    .font(.subheadline.bold())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.orange)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .padding(.top, 4)
                        }
                    }
                }

                Section(header: Text(localization.localized("help"))) {
                    NavigationLink(destination: HowToConnectView()) {
                        Label(localization.localized("instruction"), systemImage: "questionmark.circle")
                    }
                    NavigationLink(destination: FeedbackView()) {
                        Label(localization.localized("feedback"), systemImage: "bubble.left.and.bubble.right")
                    }
                    NavigationLink(destination: PrivacyPolicyView()) {
                        Label(localization.localized("privacy_policy"), systemImage: "lock.shield")
                    }
                    NavigationLink(destination: TermsView()) {
                        Label(localization.localized("terms_and_conditions"), systemImage: "doc.text")
                    }
                }

                Section(header: Text(localization.localized("account"))) {
                    HStack {
                        Image(systemName: "person.circle.fill")
                            .font(.title2)
                        VStack(alignment: .leading) {
                            Text(localization.localized("guest"))
                                .fontWeight(.semibold)
                            Text(deviceStore.isPremium ? localization.localized("premium_member") : localization.localized("free"))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                    }
                    Button(localization.localized("sign_in"), action: {
                        alertMessage = localization.localized("not_supported")
                    })
                }

                Section(header: Text(localization.localized("appearance"))) {
                    Picker(localization.localized("appearance"), selection: $appTheme) {
                        Text(localization.localized("theme_system")).tag("system")
                        Text(localization.localized("theme_light")).tag("light")
                        Text(localization.localized("theme_dark")).tag("dark")
                    }
                    .pickerStyle(SegmentedPickerStyle())

                    Toggle(isOn: $isHapticEnabled) {
                        Label(localization.localized("haptic_feedback"), systemImage: "iphone.radiowaves.left.and.right")
                    }
                }
            }
            .navigationTitle(localization.localized("tab_settings"))
            .sheet(isPresented: $showPaywall) {
                PaywallView(isPremium: $deviceStore.isPremium)
            }
            .sheet(isPresented: $showAddTvSheet) {
                NavigationView {
                    VStack(spacing: 20) {
                        Text(localization.localized("add_tv"))
                            .font(.title3.bold())
                        TextField(localization.localized("tv_name_hint"), text: $newTvName)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .padding(.horizontal)
                        TextField(localization.localized("manual_ip_hint"), text: $newTvIp)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.numbersAndPunctuation)
                            .padding(.horizontal)
                        Picker(localization.localized("select_tv_brand"), selection: $newTvProtocol) {
                            Text("Samsung Tizen").tag("samsung")
                            Text("LG webOS").tag("lg")
                            Text("Roku").tag("roku")
                            Text("Sony Bravia").tag("sony")
                            Text("Vizio SmartCast").tag("vizio")
                            Text("Android TV").tag("androidtv")
                            Text("Panasonic Viera").tag("panasonic")
                            Text("Philips JointSpace").tag("philips")
                        }
                        .pickerStyle(.menu)
                        .padding(.horizontal)

                        if newTvProtocol == "sony" {
                            SecureField(localization.localized("psk_hint"), text: $newTvPsk)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .padding(.horizontal)
                        } else if newTvProtocol == "vizio" {
                            NavigationLink(destination: VizioPairingView(initialIp: newTvIp, onPaired: { showAddTvSheet = false })) {
                                Text(localization.localized("pair_button")).font(.headline).frame(maxWidth: .infinity).padding()
                                    .background(TvIpValidator.isValidLocalIp(newTvIp) ? Color.accentColor : Color.gray)
                                    .foregroundColor(.white).cornerRadius(10)
                            }
                            .disabled(!TvIpValidator.isValidLocalIp(newTvIp))
                            .padding(.horizontal)
                        } else if newTvProtocol == "androidtv" {
                            NavigationLink(destination: AndroidTvPairingView(initialIp: newTvIp, onPaired: { showAddTvSheet = false })) {
                                Text(localization.localized("pair_button"))
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding()
                                    .background(TvIpValidator.isValidLocalIp(newTvIp) ? Color.accentColor : Color.gray)
                                    .foregroundColor(.white)
                                    .cornerRadius(10)
                            }
                            .disabled(!TvIpValidator.isValidLocalIp(newTvIp))
                            .padding(.horizontal)
                        }

                        Button(action: { showDiscovery = true }) {
                            HStack {
                                Image(systemName: "magnifyingglass")
                                Text(localization.localized("scanning_network"))
                            }
                            .font(.subheadline.bold())
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.secondary.opacity(0.15))
                            .cornerRadius(10)
                        }
                        .sheet(isPresented: $showDiscovery) {
                            TvDiscoveryView(selectedIp: $newTvIp, selectedProtocol: $newTvProtocol)
                        }

                        if newTvProtocol != "androidtv" && newTvProtocol != "vizio" {
                            Button(localization.localized("ok_btn")) {
                                let trimmedIp = newTvIp.trimmingCharacters(in: .whitespacesAndNewlines)
                                guard TvIpValidator.isValidLocalIp(trimmedIp) else { return }
                                let trimmedName = newTvName.trimmingCharacters(in: .whitespacesAndNewlines)
                                let finalName = trimmedName.isEmpty ? "\(newTvProtocol.uppercased()) TV" : trimmedName
                                let newDev = SavedTvDevice(name: finalName, ipAddress: trimmedIp, protocolType: newTvProtocol, isActive: true)
                                try? deviceStore.addDevice(newDev)
                                if newTvProtocol == "sony" && !newTvPsk.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    KeychainHelper.shared.save(key: "sony_psk_\(trimmedIp)", value: newTvPsk)
                                }
                                tvProtocol = newTvProtocol
                                newTvName = ""
                                newTvIp = ""
                                newTvPsk = ""
                                showAddTvSheet = false
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(!TvIpValidator.isValidLocalIp(newTvIp) || (newTvProtocol == "sony" && newTvPsk.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty))
                            .padding()
                        }

                        Button(localization.localized("cancel")) {
                            showAddTvSheet = false
                        }
                        .foregroundColor(.secondary)

                        Spacer()
                    }
                    .padding()
                }
            }
            .alert(localization.localized("device_management"), isPresented: $showRenameAlert) {
                TextField(localization.localized("tv_name_hint"), text: $renameText)
                Button(localization.localized("cancel"), role: .cancel) {
                    renamingDevice = nil
                }
                Button(localization.localized("ok_btn")) {
                    if let dev = renamingDevice {
                        let trimmed = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !trimmed.isEmpty {
                            try? deviceStore.renameDevice(id: dev.id, newName: trimmed)
                        }
                    }
                    renamingDevice = nil
                }
            }
            .alert(item: Binding<AlertItem?>(
                get: { alertMessage.map { AlertItem(message: $0) } },
                set: { _ in alertMessage = nil }
            )) { item in
                Alert(title: Text(localization.localized("notice")), message: Text(item.message), dismissButton: .default(Text(localization.localized("ok_btn"))))
            }
        }
    }
}
#endif
