import Foundation

public struct VizioMessageBuilder {
    public static func startPairingBody(deviceId: String = "SmartClick", deviceName: String = "SmartClick iOS") -> Data? {
        let dict: [String: Any] = [
            "DEVICE_ID": deviceId,
            "DEVICE_NAME": deviceName
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    public static func pairBody(deviceId: String = "SmartClick", challengeType: Int, pin: String, pairingReqToken: Int) -> Data? {
        let dict: [String: Any] = [
            "DEVICE_ID": deviceId,
            "CHALLENGE_TYPE": challengeType,
            "RESPONSE_VALUE": pin,
            "PAIRING_REQ_TOKEN": pairingReqToken
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    public static func cancelPairingBody(deviceId: String = "SmartClick", challengeType: Int = 1, pairingReqToken: Int = 0) -> Data? {
        let dict: [String: Any] = [
            "DEVICE_ID": deviceId,
            "CHALLENGE_TYPE": challengeType,
            "RESPONSE_VALUE": "1111",
            "PAIRING_REQ_TOKEN": pairingReqToken
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    public static func keyCommandBody(codeset: Int, code: Int) -> Data? {
        let dict: [String: Any] = [
            "KEYLIST": [
                [
                    "CODESET": codeset,
                    "CODE": code,
                    "ACTION": "KEYPRESS"
                ]
            ]
        ]
        return try? JSONSerialization.data(withJSONObject: dict)
    }

    public static func parseResponseStatus(_ data: Data) -> Bool {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let status = json["STATUS"] as? [String: Any],
              let result = status["RESULT"] as? String else {
            return false
        }
        return result.lowercased() == "success"
    }
}
