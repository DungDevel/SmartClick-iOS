import Foundation

public struct DlnaMessageBuilder {
    public static func searchMessage(tvIp: String) -> String {
        return "M-SEARCH * HTTP/1.1\r\n" +
               "HOST: \(tvIp):1900\r\n" +
               "MAN: \"ssdp:discover\"\r\n" +
               "ST: urn:schemas-upnp-org:service:AVTransport:1\r\n\r\n"
    }

    public static func quotedSoapAction(_ action: String) -> String {
        return "\"" + action + "\""
    }

    public static func escapeXml(_ string: String) -> String {
        return string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }

    public static func setAVTransportUriSoap(mediaUrl: String, isVideo: Bool = false) -> (soapAction: String, body: String) {
        let escapedUrl = escapeXml(mediaUrl)
        let itemClass = isVideo ? "object.item.videoItem" : "object.item.imageItem.photo"
        let protocolInfo = isVideo ? "http-get:*:video/mp4:*" : "http-get:*:image/jpeg:*"
        let title = isVideo ? "SmartClick Video" : "SmartClick Image"

        let didl = escapeXml("""
        <DIDL-Lite xmlns="urn:schemas-upnp-org:metadata-1-0/DIDL-Lite/" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:upnp="urn:schemas-upnp-org:metadata-1-0/upnp/">
          <item id="1" parentID="0" restricted="1">
            <dc:title>\(title)</dc:title>
            <upnp:class>\(itemClass)</upnp:class>
            <res protocolInfo="\(protocolInfo)">\(escapedUrl)</res>
          </item>
        </DIDL-Lite>
        """)

        let body = """
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body>
            <u:SetAVTransportURI xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">
              <InstanceID>0</InstanceID>
              <CurrentURI>\(escapedUrl)</CurrentURI>
              <CurrentURIMetaData>\(didl)</CurrentURIMetaData>
            </u:SetAVTransportURI>
          </s:Body>
        </s:Envelope>
        """
        return ("urn:schemas-upnp-org:service:AVTransport:1#SetAVTransportURI", body)
    }

    public static func playSoap() -> (soapAction: String, body: String) {
        let body = """
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body>
            <u:Play xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">
              <InstanceID>0</InstanceID>
              <Speed>1</Speed>
            </u:Play>
          </s:Body>
        </s:Envelope>
        """
        return ("urn:schemas-upnp-org:service:AVTransport:1#Play", body)
    }

    public static func pauseSoap() -> (soapAction: String, body: String) {
        let body = """
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body>
            <u:Pause xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">
              <InstanceID>0</InstanceID>
            </u:Pause>
          </s:Body>
        </s:Envelope>
        """
        return ("urn:schemas-upnp-org:service:AVTransport:1#Pause", body)
    }

    public static func stopSoap() -> (soapAction: String, body: String) {
        let body = """
        <?xml version="1.0" encoding="utf-8"?>
        <s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" s:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/">
          <s:Body>
            <u:Stop xmlns:u="urn:schemas-upnp-org:service:AVTransport:1">
              <InstanceID>0</InstanceID>
            </u:Stop>
          </s:Body>
        </s:Envelope>
        """
        return ("urn:schemas-upnp-org:service:AVTransport:1#Stop", body)
    }
}
