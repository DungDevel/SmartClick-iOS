import SwiftUI

struct AppsView: View {
    let installedApps = [
        ("Netflix", "N", Color.red),
        ("YouTube", "▶", Color.red),
        ("Prime Video", "prime", Color.blue),
        ("HBO Max", "HBO", Color.purple),
        ("Apple TV", "tv", Color.black),
        ("Disney+", "Disney+", Color.blue),
        ("ESPN", "ESPN", Color.red),
        ("Hulu", "hulu", Color.green),
        ("Megogo", "M", Color.orange)
    ]

    let channels = [
        ("Netflix", "popular"),
        ("Disney+", "recommended"),
        ("HBO Max", "trending"),
        ("Prime Video", "recommended"),
        ("Crunchyroll", "anime"),
        ("Spotify", "music"),
        ("Bloomberg", "news"),
        ("MyTuner", "radio")
    ]

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Banner Ad Placeholder (as per Figma notes for static screens like Apps & Channels)
                    HStack {
                        Image(systemName: "megaphone.fill")
                            .foregroundColor(.accentColor)
                        Text("Ad Banner (Apps & Channels)")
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

                    // Your TV's installed apps section
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Your TV's installed apps")
                                .font(.headline)
                            Spacer()
                            Text("PRO")
                                .font(.caption2.bold())
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange)
                                .foregroundColor(.white)
                                .cornerRadius(4)
                        }

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 12)], spacing: 12) {
                            ForEach(installedApps, id: \.0) { app in
                                VStack(spacing: 8) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(app.2.opacity(0.2))
                                            .frame(height: 70)
                                        Text(app.1)
                                            .font(.title2.bold())
                                            .foregroundColor(app.2)
                                    }
                                    Text(app.0)
                                        .font(.caption)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }

                    Divider()

                    // Channels section
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Channels")
                            .font(.headline)

                        ForEach(channels, id: \.0) { channel in
                            HStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.accentColor.opacity(0.2))
                                    .frame(width: 40, height: 40)
                                    .overlay(
                                        Text(String(channel.0.prefix(1)))
                                            .font(.headline)
                                    )
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(channel.0)
                                        .font(.subheadline.bold())
                                    Text(channel.1.capitalized)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: "star.fill")
                                    .foregroundColor(.yellow)
                            }
                            .padding(8)
                            .background(Color.secondary.opacity(0.08))
                            .cornerRadius(12)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Apps & Channels")
        }
    }
}
