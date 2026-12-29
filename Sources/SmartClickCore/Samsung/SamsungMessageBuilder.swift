import Foundation

public struct SamsungMessageBuilder {
    public static func buildKeyCommand(key: String, type: String = "BUTTON_PRESS") -> String? {
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": type,
                "Data_type": "KEY",
                "Data": key,
                "TypeOfKey": "BUTTON_PRESS"
            ]
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }
}
