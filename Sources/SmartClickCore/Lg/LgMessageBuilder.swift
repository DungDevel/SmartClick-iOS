import Foundation

public struct LgMessageBuilder {
    public static func buildRegisterMessage(clientKey: String?, id: String = "register_0") -> String? {
        let permissions: [String] = [
            "LAUNCH", "LAUNCH_WEBAPP", "APP_TO_APP", "CLOSE", "TEST_OPEN", "TEST_PROTECTED",
            "CONTROL_AUDIO", "CONTROL_DISPLAY", "CONTROL_INPUT_JOYSTICK", "CONTROL_INPUT_MEDIA_RECORDING",
            "CONTROL_INPUT_MEDIA_PLAYBACK", "CONTROL_INPUT_TV", "CONTROL_POWER", "READ_APP_STATUS",
            "READ_CURRENT_CHANNEL", "READ_INPUT_DEVICE_LIST", "READ_NETWORK_STATE", "READ_RUNNING_APPS",
            "READ_TV_CHANNEL_LIST", "WRITE_NOTIFICATION_TOAST", "READ_POWER_STATE", "READ_COUNTRY_INFO"
        ]

        var payload: [String: Any] = [
            "forcePairing": false,
            "manifest": [
                "permissions": permissions,
                "manifestVersion": 1
            ]
        ]
        if let key = clientKey {
            payload["client-key"] = key
        }

        let message: [String: Any] = [
            "type": "register",
            "id": id,
            "payload": payload
        ]

        guard let data = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }

    public static func buildSsapRequest(uri: String, id: String, payload: [String: Any]? = nil) -> String? {
        var message: [String: Any] = [
            "type": "request",
            "id": id,
            "uri": uri
        ]
        if let payload = payload {
            message["payload"] = payload
        }

        guard let data = try? JSONSerialization.data(withJSONObject: message),
              let jsonString = String(data: data, encoding: .utf8) else {
            return nil
        }
        return jsonString
    }

    public static func buildInsertTextRequest(text: String, id: String) -> String? {
        let payload: [String: Any] = [
            "text": text,
            "replace": 0
        ]
        return buildSsapRequest(uri: "ssap://com.webos.service.ime/insertText", id: id, payload: payload)
    }

    public static func buildLaunchAppRequest(appId: String, id: String) -> String? {
        let payload: [String: Any] = ["id": appId]
        return buildSsapRequest(uri: "ssap://system.launcher/launch", id: id, payload: payload)
    }

    public static func buildListAppsRequest(id: String) -> String? {
        return buildSsapRequest(uri: "ssap://com.webos.applicationManager/listApps", id: id)
    }

    public static func buildPointerButtonPayload(name: String) -> String {
        return "type:button\nname:\(name)\n\n"
    }
}
