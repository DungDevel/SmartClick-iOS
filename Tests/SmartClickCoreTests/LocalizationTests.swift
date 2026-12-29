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
}
