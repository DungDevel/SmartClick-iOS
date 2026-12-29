import Foundation

public struct ChannelCatalog {
    public static let defaultChannelsJson = """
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
      },
      {
        "name": "Netflix",
        "id": "app:netflix",
        "protocol_ids": {
          "lgwebos": "netflix",
          "androidtv": "com.netflix.ninja",
          "roku": "12",
          "samsung": "11101200001"
        },
        "keywords": ["netflix"],
        "category": "apps",
        "symbol": "NETFLIX",
        "type": "app"
      },
      {
        "name": "Prime Video",
        "id": "app:prime_video",
        "protocol_ids": {
          "lgwebos": "amazon",
          "androidtv": "com.amazon.amazonvideo.livingroom",
          "roku": "13",
          "samsung": "3201512006785"
        },
        "keywords": ["prime video"],
        "category": "apps",
        "symbol": "PRIME_VIDEO",
        "type": "app"
      },
      {
        "name": "Disney+",
        "id": "app:disney_plus",
        "protocol_ids": {
          "lgwebos": "disney",
          "androidtv": "com.disney.disneyplus",
          "roku": "291097",
          "samsung": "3201901017640"
        },
        "keywords": ["disney"],
        "category": "apps",
        "symbol": "DISNEY_PLUS",
        "type": "app"
      },
      {
        "name": "Spotify",
        "id": "app:spotify",
        "protocol_ids": {
          "lgwebos": "spotify",
          "androidtv": "com.spotify.tv.android",
          "roku": "19977",
          "samsung": "3201606009684"
        },
        "keywords": ["spotify"],
        "category": "apps",
        "symbol": "SPOTIFY",
        "type": "app"
      },
      {
        "name": "Apple TV",
        "id": "app:apple_tv",
        "protocol_ids": {
          "lgwebos": "apple.app",
          "androidtv": "com.apple.atve.androidtv.appletv",
          "roku": "551012",
          "samsung": "3201807016597"
        },
        "keywords": ["apple tv"],
        "category": "apps",
        "symbol": "APPLE_TV",
        "type": "app"
      },
      {
        "name": "HBO Max",
        "id": "app:hbo_max",
        "protocol_ids": {
          "lgwebos": "hbo.max",
          "androidtv": "com.hbo.hbonow",
          "roku": "61322",
          "samsung": "3201601007230"
        },
        "keywords": ["hbo max"],
        "category": "apps",
        "symbol": "HBO_MAX",
        "type": "app"
      }
    ]
    """

    public static func loadChannels() -> [TvAppModel] {
        guard let data = defaultChannelsJson.data(using: .utf8),
              let apps = try? JSONDecoder().decode([TvAppModel].self, from: data) else {
            return []
        }
        return apps
    }
}
