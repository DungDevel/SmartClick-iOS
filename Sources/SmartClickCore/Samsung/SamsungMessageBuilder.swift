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

    public static func buildTextEmitMessage() -> String? {
        let payload: [String: Any] = [
            "method": "ms.channel.emit",
            "params": [
                "event": "custom.remote.textReceived",
                "to": "broadcast"
            ]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }

    public static func buildTextStringMessage(text: String) -> String? {
        let base64Text = Data(text.utf8).base64EncodedString()
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "Cmd": base64Text,
                "DataOfCmd": "base64",
                "TypeOfRemote": "SendInputString"
            ]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }

    public static func buildTextEndMessage() -> String? {
        let payload: [String: Any] = [
            "method": "ms.remote.control",
            "params": [
                "TypeOfRemote": "SendInputEnd"
            ]
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }
}
