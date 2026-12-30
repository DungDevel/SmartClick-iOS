import Foundation

public struct DlnaDescriptionParser {
    public static func parseLocationHeader(from ssdpResponse: String) -> String? {
        let lines = ssdpResponse.components(separatedBy: .newlines)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().hasPrefix("location:") {
                let loc = trimmed.dropFirst(9).trimmingCharacters(in: .whitespacesAndNewlines)
                return String(loc)
            }
        }
        return nil
    }

    public static func parseControlUrl(xml: String, locationUrl: String, tvIp: String) -> String? {
        guard let locationURL = URL(string: locationUrl),
              let baseHost = locationURL.host,
              baseHost == tvIp else {
            return nil
        }

        let serviceBlocks = xml.components(separatedBy: "<service>")
        var rawControlUrl: String? = nil

        for block in serviceBlocks {
            if block.contains("AVTransport") {
                if let startRange = block.range(of: "<controlURL>"),
                   let endRange = block.range(of: "</controlURL>") {
                    let urlStr = String(block[startRange.upperBound..<endRange.lowerBound])
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    rawControlUrl = urlStr
                    break
                }
            }
        }

        guard let control = rawControlUrl else { return nil }

        let resolvedUrl: URL?
        if control.hasPrefix("http://") || control.hasPrefix("https://") {
            resolvedUrl = URL(string: control)
        } else if control.hasPrefix("/") {
            let scheme = locationURL.scheme ?? "http"
            let portStr = locationURL.port.map { ":\($0)" } ?? ""
            resolvedUrl = URL(string: "\(scheme)://\(tvIp)\(portStr)\(control)")
        } else {
            resolvedUrl = URL(string: control, relativeTo: locationURL)
        }

        guard let finalUrl = resolvedUrl,
              let finalHost = finalUrl.host,
              finalHost == tvIp else {
            return nil
        }

        return finalUrl.absoluteString
    }
}
