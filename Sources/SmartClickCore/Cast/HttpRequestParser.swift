import Foundation

public struct HttpRequest: Sendable {
    public let method: String
    public let path: String
    public let rangeHeader: String?
}

public struct HttpRange: Sendable, Equatable {
    public let start: Int
    public let end: Int?
}

public struct HttpRangeResponse: Sendable, Equatable {
    public let statusCode: Int
    public let statusMessage: String
    public let contentRange: String?
    public let contentLength: Int
    public let startOffset: Int
    public let endOffset: Int
}

public struct HttpRequestParser {
    public static func parseRequest(_ requestString: String) -> HttpRequest? {
        let lines = requestString.components(separatedBy: "\r\n")
        guard let requestLine = lines.first else { return nil }
        let parts = requestLine.components(separatedBy: " ")
        guard parts.count >= 2 else { return nil }

        let method = parts[0]
        let path = parts[1]

        var rangeHeader: String? = nil
        for line in lines {
            if line.lowercased().hasPrefix("range:") {
                rangeHeader = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
            }
        }

        return HttpRequest(method: method, path: path, rangeHeader: rangeHeader)
    }

    public static func parseRange(_ rangeHeader: String?, totalSize: Int) -> HttpRange? {
        guard let header = rangeHeader, header.hasPrefix("bytes=") else { return nil }
        let spec = header.dropFirst(6)
        let parts = spec.components(separatedBy: "-")
        guard let startStr = parts.first, let start = Int(startStr) else { return nil }

        let end: Int? = (parts.count > 1 && !parts[1].isEmpty) ? Int(parts[1]) : nil
        return HttpRange(start: start, end: end)
    }

    public static func makeRangeResponse(totalSize: Int, rangeHeader: String?) -> HttpRangeResponse {
        if let range = parseRange(rangeHeader, totalSize: totalSize) {
            let start = min(range.start, totalSize - 1)
            let end = min(range.end ?? (totalSize - 1), totalSize - 1)
            if start > end {
                return HttpRangeResponse(statusCode: 416, statusMessage: "Range Not Satisfiable", contentRange: "bytes */\(totalSize)", contentLength: 0, startOffset: 0, endOffset: 0)
            }
            let length = end - start + 1
            let contentRange = "bytes \(start)-\(end)/\(totalSize)"
            return HttpRangeResponse(statusCode: 206, statusMessage: "Partial Content", contentRange: contentRange, contentLength: length, startOffset: start, endOffset: end)
        } else {
            return HttpRangeResponse(statusCode: 200, statusMessage: "OK", contentRange: nil, contentLength: totalSize, startOffset: 0, endOffset: totalSize - 1)
        }
    }
}
