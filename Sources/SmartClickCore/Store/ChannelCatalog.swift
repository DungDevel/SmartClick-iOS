import Foundation

public struct ChannelCatalog {
    public static func loadChannels(jsonString: String? = nil) -> [TvAppModel] {
        let content = jsonString ?? defaultChannelsJson
        guard let data = content.data(using: .utf8),
              let apps = try? JSONDecoder().decode([TvAppModel].self, from: data) else {
            return []
        }
        return apps
    }

    private static let defaultChannelsJson = """
    [
      {
        "name": "YouTube",
        "id": "app:youtube",
        "protocol_ids": {
          "lgwebos": "youtube.logan",
          "androidtv": "com.google.android.youtube.tv",
          "roku": "837",
          "samsung": "111299001912"
        },
        "keywords": ["youtube"],
        "category": "apps",
        "symbol": "YOUTUBE",
        "type": "app"
      }
    ]
    """
}
