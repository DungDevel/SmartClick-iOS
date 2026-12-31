import Foundation

public struct HttpRequest: Sendable {
    public let method: String
    public let path: String
    public let rangeHeader: String?
}

public struct HttpRange: Sendable, Equatable {
    public let start: Int
    public let end: Int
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
        let spec = header.dropFirst(6).trimmingCharacters(in: .whitespaces)
        let parts = spec.components(separatedBy: "-")
        guard parts.count >= 2 else { return nil }

        let startStr = parts[0].trimmingCharacters(in: .whitespaces)
        let endStr = parts[1].trimmingCharacters(in: .whitespaces)

        if totalSize == 0 {
            return HttpRange(start: 0, end: 0)
        }

        if startStr.isEmpty && !endStr.isEmpty {
            // bytes=-N (last N bytes)
            guard let n = Int(endStr), n > 0 else { return nil }
            let start = max(0, totalSize - n)
            let end = totalSize - 1
            return HttpRange(start: start, end: end)
        } else if !startStr.isEmpty && endStr.isEmpty {
            // bytes=N-
            guard let start = Int(startStr) else { return nil }
            let end = totalSize - 1
            return HttpRange(start: start, end: end)
        } else if !startStr.isEmpty && !endStr.isEmpty {
            // bytes=N-M
            guard let start = Int(startStr), let end = Int(endStr) else { return nil }
            return HttpRange(start: start, end: end)
        }
        return nil
    }

    public static func makeRangeResponse(totalSize: Int, rangeHeader: String?) -> HttpRangeResponse {
        if totalSize == 0 {
            if rangeHeader != nil {
                return HttpRangeResponse(statusCode: 416, statusMessage: "Range Not Satisfiable", contentRange: "bytes */0", contentLength: 0, startOffset: 0, endOffset: 0)
            }
            return HttpRangeResponse(statusCode: 200, statusMessage: "OK", contentRange: nil, contentLength: 0, startOffset: 0, endOffset: 0)
        }

        if let range = parseRange(rangeHeader, totalSize: totalSize) {
            let start = range.start
            let end = min(range.end, totalSize - 1)
            if start >= totalSize || start > end {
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
