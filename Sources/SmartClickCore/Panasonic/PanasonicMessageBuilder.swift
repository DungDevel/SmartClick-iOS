import Foundation

public struct PanasonicMessageBuilder {
    public static func controlUrl(ip: String) -> URL? {
        return URL(string: "http://\(ip):55000/nrc/control_0")
    }

    public static func sendKeySoap(keyEvent: String) -> (soapAction: String, body: String) {
        let action = "X_SendKey"
        let soapAction = "\"urn:panasonic-com:service:p00NetworkControl:1#\(action)\""
        let body = "<?xml version=\"1.0\" encoding=\"utf-8\"?><s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><m:X_SendKey xmlns:m=\"urn:panasonic-com:service:p00NetworkControl:1\"><X_KeyEvent>\(keyEvent)</X_KeyEvent></m:X_SendKey></s:Body></s:Envelope>"
        return (soapAction, body)
    }

    public static func launchAppSoap(appId: String) -> (soapAction: String, body: String) {
        let action = "X_LaunchApp"
        let soapAction = "\"urn:panasonic-com:service:p00NetworkControl:1#\(action)\""
        let body = "<?xml version=\"1.0\" encoding=\"utf-8\"?><s:Envelope xmlns:s=\"http://schemas.xmlsoap.org/soap/envelope/\" s:encodingStyle=\"http://schemas.xmlsoap.org/soap/encoding/\"><s:Body><m:X_LaunchApp xmlns:m=\"urn:panasonic-com:service:p00NetworkControl:1\"><X_AppType>vc_app</X_AppType><X_LaunchKeyword>product_id=\(appId)</X_LaunchKeyword></m:X_LaunchApp></s:Body></s:Envelope>"
        return (soapAction, body)
    }
}
