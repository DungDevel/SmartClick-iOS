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

        let keysToCheck = [
            "language", "saved_tvs", "no_saved_tv", "remove", "tab_remote",
            "upgrade_to_premium", "premium_required", "update_now", "help",
            "instruction", "feedback", "privacy_policy", "terms_and_conditions",
            "account", "guest", "premium_member", "free", "sign_in",
            "auth_delete_account", "appearance", "theme_dark", "theme_light",
            "haptic_feedback", "notice", "ok_btn", "add_tv", "connect_tv",
            "manual_ip_hint", "cancel", "connecting", "connected", "disconnect",
            "confirm_on_tv_message", "failed", "ip_address_label", "try_again",
            "back", "btn_home", "btn_menu", "vol", "ch", "delete", "shot",
            "config", "voice_search", "swipe_to_navigate", "exit", "apps_no_tv_title",
            "apps_no_tv_description", "channels_apps_loading", "channels_apps_error_unknown",
            "channels_apps_retry", "channels_apps_empty", "ad_label", "pro_badge",
            "your_tv_apps", "tab_channels", "channels_apps_error_connection",
            "channels_app_launch_failed", "command_not_supported", "channels_app_launch_success",
            "cast_title", "feature_coming_soon_no_args", "cast_desc", "tab_cast",
            "copy_logs", "clear_logs", "activity_logs", "no_connection_logs",
            "connection_logs_title", "auth_sign_in_title", "auth_sign_in_optional_subtitle",
            "email", "log_in", "continue_with_google", "sign_in", "auth_use_without_account",
            "smartclick_premium", "unlimited_devices", "weekly_pass", "annual_pass",
            "lifetime_access", "unlock_all_features", "start_free_trial", "best_value",
            "billing_error_canceled", "choose_language", "choose_language_desc",
            "continue_btn", "universal_remote_subtitle", "control_tv_desc", "get_started",
            "select_tv_brand", "what_brand_tv", "manual_ip_title"
        ]

        for key in keysToCheck {
            XCTAssertNotNil(enDict[key], "en.json is missing key used in code: \(key)")
        }
    }
}
