import Foundation

public struct PhilipsDiscovery {
    public static func parseSystemResponse(_ data: Data) -> (name: String, model: String)? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let name = json["name"] as? String, !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              let model = json["model"] as? String, !model.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return (name: name, model: model)
    }
}
