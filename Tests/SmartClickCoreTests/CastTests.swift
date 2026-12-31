import XCTest
@testable import SmartClickCore

final class CastTests: XCTestCase {
    func testDlnaMessageBuilderXmlEscaping() {
        let urlWithAmp = "http://192.168.1.10:8080/media?id=1&type=jpeg"
        let soap = DlnaMessageBuilder.setAVTransportUriSoap(mediaUrl: urlWithAmp, isVideo: false)
        XCTAssertTrue(soap.body.contains("&amp;"))
        XCTAssertFalse(soap.body.contains("&type"))
        XCTAssertEqual(soap.soapAction, "urn:schemas-upnp-org:service:AVTransport:1#SetAVTransportURI")
        XCTAssertTrue(soap.body.contains("object.item.imageItem.photo"))
        XCTAssertTrue(soap.body.contains("SmartClick Image"))

        let videoSoap = DlnaMessageBuilder.setAVTransportUriSoap(mediaUrl: urlWithAmp, isVideo: true)
        XCTAssertTrue(videoSoap.body.contains("object.item.videoItem"))
        XCTAssertTrue(videoSoap.body.contains("video/mp4"))
        XCTAssertTrue(videoSoap.body.contains("SmartClick Video"))

        let play = DlnaMessageBuilder.playSoap()
        XCTAssertEqual(play.soapAction, "urn:schemas-upnp-org:service:AVTransport:1#Play")

        let pause = DlnaMessageBuilder.pauseSoap()
        XCTAssertEqual(pause.soapAction, "urn:schemas-upnp-org:service:AVTransport:1#Pause")
        XCTAssertTrue(pause.body.contains("Pause"))

        let stop = DlnaMessageBuilder.stopSoap()
        XCTAssertEqual(stop.soapAction, "urn:schemas-upnp-org:service:AVTransport:1#Stop")
    }

    func testQuotedSoapAction() {
        let action = "urn:schemas-upnp-org:service:AVTransport:1#Play"
        let quoted = DlnaMessageBuilder.quotedSoapAction(action)
        XCTAssertEqual(quoted, "\"urn:schemas-upnp-org:service:AVTransport:1#Play\"")
    }

    func testSearchMessage() {
        let search = DlnaMessageBuilder.searchMessage(tvIp: "192.168.1.100")
        XCTAssertTrue(search.contains("HOST: 192.168.1.100:1900"))
        XCTAssertFalse(search.contains("MX:"))
        XCTAssertTrue(search.contains("MAN: \"ssdp:discover\""))
    }

    func testDlnaDescriptionParser() {
        let ssdp = "HTTP/1.1 200 OK\r\nLOCATION: http://192.168.1.50:49152/description.xml\r\n\r\n"
        let location = DlnaDescriptionParser.parseLocationHeader(from: ssdp)
        XCTAssertEqual(location, "http://192.168.1.50:49152/description.xml")

        let xmlAbs = """
        <root>
          <device>
            <serviceList>
              <service>
                <serviceType>urn:schemas-upnp-org:service:AVTransport:1</serviceType>
                <controlURL>http://192.168.1.50:49152/AVTransport/control</controlURL>
              </service>
            </serviceList>
          </device>
        </root>
        """
        let absControl = DlnaDescriptionParser.parseControlUrl(xml: xmlAbs, locationUrl: "http://192.168.1.50:49152/description.xml", tvIp: "192.168.1.50")
        XCTAssertEqual(absControl, "http://192.168.1.50:49152/AVTransport/control")

        let xmlRel = """
        <root>
          <device>
            <serviceList>
              <service>
                <serviceType>urn:schemas-upnp-org:service:AVTransport:1</serviceType>
                <controlURL>/AVTransport/control</controlURL>
              </service>
            </serviceList>
          </device>
        </root>
        """
        let relControl = DlnaDescriptionParser.parseControlUrl(xml: xmlRel, locationUrl: "http://192.168.1.50:49152/description.xml", tvIp: "192.168.1.50")
        XCTAssertEqual(relControl, "http://192.168.1.50:49152/AVTransport/control")

        // Strange / different host rejected
        let foreignControl = DlnaDescriptionParser.parseControlUrl(xml: xmlAbs, locationUrl: "http://10.0.0.1:49152/description.xml", tvIp: "192.168.1.50")
        XCTAssertNil(foreignControl)
    }

    func testLocalMediaServerHeaders() {
        let headers = LocalMediaServer.makeHttpResponseHeaders(
            statusCode: 200,
            statusMessage: "OK",
            contentType: "image/jpeg",
            contentLength: 1024,
            contentRange: nil,
            isVideo: false
        )
        XCTAssertTrue(headers.contains("transferMode.dlna.org: Interactive"))

        let videoHeaders = LocalMediaServer.makeHttpResponseHeaders(
            statusCode: 200,
            statusMessage: "OK",
            contentType: "video/mp4",
            contentLength: 2048,
            contentRange: nil,
            isVideo: true
        )
        XCTAssertTrue(videoHeaders.contains("transferMode.dlna.org: Streaming"))
    }
}
