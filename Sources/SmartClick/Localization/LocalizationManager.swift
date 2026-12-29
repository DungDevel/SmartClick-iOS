#if canImport(SwiftUI)
import Foundation
import Combine

public enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case english = "en"
    case vietnamese = "vi"

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .english: return "English"
        case .vietnamese: return "Tiếng Việt"
        }
    }
}

@MainActor
public class LocalizationManager: ObservableObject {
    public static let shared = LocalizationManager()
    @Published public var currentLanguage: AppLanguage {
        didSet {
            UserDefaults.standard.set(currentLanguage.rawValue, forKey: "app_language")
        }
    }

    private init() {
        let saved = UserDefaults.standard.string(forKey: "app_language") ?? "en"
        self.currentLanguage = AppLanguage(rawValue: saved) ?? .english
    }

    public func localized(_ key: String) -> String {
        switch currentLanguage {
        case .vietnamese:
            switch key {
            case "remote": return "Điều khiển"
            case "apps": return "Ứng dụng"
            case "cast": return "Truyền phát"
            case "settings": return "Cài đặt"
            case "connect": return "Kết nối"
            case "disconnect": return "Ngắt kết nối"
            case "saved_tvs": return "Danh sách TV đã lưu"
            case "add_tv": return "Thêm TV"
            case "login": return "Đăng nhập"
            case "guest": return "Khách (Guest)"
            case "not_supported": return "Tính năng chưa hỗ trợ"
            case "premium_required": return "Tài khoản miễn phí chỉ lưu tối đa 1 TV. Nâng cấp Premium để thêm TV."
            case "welcome": return "Chào mừng đến với SmartClick"
            case "select_language": return "Chọn ngôn ngữ"
            case "select_brand": return "Chọn hãng TV"
            case "enter_ip": return "Nhập địa chỉ IP TV"
            default: return key
            }
        case .english:
            fallthrough
        default:
            switch key {
            case "remote": return "Remote"
            case "apps": return "Apps"
            case "cast": return "Cast"
            case "settings": return "Settings"
            case "connect": return "Connect"
            case "disconnect": return "Disconnect"
            case "saved_tvs": return "Saved TVs"
            case "add_tv": return "Add TV"
            case "login": return "Login"
            case "guest": return "Guest"
            case "not_supported": return "Not supported yet"
            case "premium_required": return "Free tier allows only 1 saved TV. Upgrade to Premium for unlimited TVs."
            case "welcome": return "Welcome to SmartClick"
            case "select_language": return "Select Language"
            case "select_brand": return "Select TV Brand"
            case "enter_ip": return "Enter TV IP Address"
            default: return key
            }
        }
    }
}
#endif
