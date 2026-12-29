import Foundation

public struct ChannelCatalog {
    public static func loadChannels(jsonString: String? = nil) -> [TvAppModel] {
        let data: Data?
        if let jsonString = jsonString {
            data = jsonString.data(using: .utf8)
        } else if let url = Bundle.module.url(forResource: "channels", withExtension: "json") {
            data = try? Data(contentsOf: url)
        } else {
            data = nil
        }
        guard let data = data,
              let apps = try? JSONDecoder().decode([TvAppModel].self, from: data) else {
            return []
        }
        return apps
    }
}
