import XCTest
@testable import SmartClickCore

final class LocalizationTests: XCTestCase {
    func testAllLanguagesLoadFromJson() {
        let langs = ["en", "vi", "ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]
        for lang in langs {
            let url = Bundle.module.url(forResource: lang, withExtension: "json")
            XCTAssertNotNil(url, "Missing translation json for \(lang)")
            if let url = url,
               let data = try? Data(contentsOf: url),
               let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] {
                XCTAssertFalse(dict.isEmpty, "Dictionary for \(lang) is empty")
            } else {
                XCTFail("Failed to parse json for \(lang)")
            }
        }
    }

    func testSourceCodeKeysExistInEnglish() {
        guard let url = Bundle.module.url(forResource: "en", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let enDict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            XCTFail("Could not load en.json")
            return
        }

        let fileManager = FileManager.default
        let currentPath = fileManager.currentDirectoryPath
        let sourcesPath = (currentPath as NSString).appendingPathComponent("Sources")

        let subpaths = fileManager.subpaths(atPath: sourcesPath) ?? []
        let swiftFiles = subpaths.filter { $0.hasSuffix(".swift") }.map { (sourcesPath as NSString).appendingPathComponent($0) }
        XCTAssertFalse(swiftFiles.isEmpty, "No swift source files found at \(sourcesPath)")

        var foundKeys = Set<String>()
        let pattern = #"\.localized\(\s*"([^"]+)"\s*(?:,|\))"#

        for filePath in swiftFiles {
            if let content = try? String(contentsOfFile: filePath, encoding: .utf8) {
                let regex = try? NSRegularExpression(pattern: pattern, options: [])
                let nsRange = NSRange(content.startIndex..<content.endIndex, in: content)
                regex?.enumerateMatches(in: content, options: [], range: nsRange) { match, _, _ in
                    if let matchRange = match?.range(at: 1),
                       let swiftRange = Range(matchRange, in: content) {
                        let key = String(content[swiftRange])
                        foundKeys.insert(key)
                    }
                }
            }
        }

        XCTAssertFalse(foundKeys.isEmpty, "No localized keys found in source code")

        for key in foundKeys {
            XCTAssertNotNil(enDict[key], "en.json is missing key found in source code: \(key)")
        }
    }

    func testAllLanguagesHaveAllKeysAndPlaceholderCounts() {
        let langs = ["en", "vi", "ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]
        guard let enUrl = Bundle.module.url(forResource: "en", withExtension: "json"),
              let enData = try? Data(contentsOf: enUrl),
              let enDict = try? JSONSerialization.jsonObject(with: enData) as? [String: String] else {
            XCTFail("Could not load en.json")
            return
        }

        for lang in langs {
            guard let url = Bundle.module.url(forResource: lang, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
                XCTFail("Could not load \(lang).json")
                continue
            }

            for (key, enVal) in enDict {
                guard let langVal = dict[key] else {
                    XCTFail("\(lang).json is missing key: \(key)")
                    continue
                }
                let enPercentCount = enVal.components(separatedBy: "%@").count - 1
                let langPercentCount = langVal.components(separatedBy: "%@").count - 1
                XCTAssertEqual(enPercentCount, langPercentCount, "Placeholder count mismatch for key '\(key)' in \(lang).json (expected \(enPercentCount), got \(langPercentCount))")
            }
        }
    }

    func testTranslationsHaveNoUntranslatedEnglishStringsWithSpaces() {
        let langs = ["ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]
        guard let enUrl = Bundle.module.url(forResource: "en", withExtension: "json"),
              let enData = try? Data(contentsOf: enUrl),
              let enDict = try? JSONSerialization.jsonObject(with: enData) as? [String: String] else {
            XCTFail("Could not load en.json")
            return
        }

        let exceptions: [String: String] = [:]

        for lang in langs {
            guard let url = Bundle.module.url(forResource: lang, withExtension: "json"),
                  let data = try? Data(contentsOf: url),
                  let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
                XCTFail("Could not load \(lang).json")
                continue
            }

            for (key, enVal) in enDict {
                if enVal.contains(" ") {
                    if key.hasPrefix("language_") || key == "app_version_info" || key == "smartclick_premium" || key == "psk_hint" {
                        continue
                    }
                    if let langVal = dict[key] {
                        let exceptionKey = "\(lang).\(key)"
                        if exceptions[exceptionKey] != nil {
                            continue
                        }
                        XCTAssertNotEqual(langVal, enVal, "Language '\(lang)' has untranslated English string with space for key '\(key)': '\(enVal)'")
                    }
                }
            }
        }
    }
}
