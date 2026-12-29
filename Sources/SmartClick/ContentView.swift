import SwiftUI

struct ContentView: View {
    @StateObject private var controller = FakeTvController()
    @AppStorage("isDarkMode") private var isDarkMode: Bool = false

    var body: some View {
        TabView {
            NavigationView {
                RemoteView(controller: controller)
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
