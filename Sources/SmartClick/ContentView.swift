#if canImport(SwiftUI)
import SwiftUI
import SmartClickCore

struct ContentView: View {
    @StateObject private var samsungController = SamsungTizenController()
    @StateObject private var lgController = LgWebOsController()
    @AppStorage("tvProtocol") private var tvProtocol: String = "samsung"
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false

    var body: some View {
        TabView {
            NavigationView {
                VStack(spacing: 0) {
                    Picker("TV Protocol", selection: $tvProtocol) {
                        Text("Samsung Tizen").tag("samsung")
                        Text("LG webOS").tag("lg")
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()

                    if tvProtocol == "samsung" {
                        RemoteView(controller: samsungController)
                    } else {
                        RemoteView(controller: lgController)
                    }
                }
            }
            .tabItem {
                Label("Remote", systemImage: "tv.fill")
            }

            AppsView()
                .tabItem {
                    Label("Apps", systemImage: "square.grid.2x2.fill")
                }

            CastView()
                .tabItem {
                    Label("Cast", systemImage: "tv.badge.wifi")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .preferredColorScheme(isDarkMode ? .dark : .light)
    }
}
#endif
