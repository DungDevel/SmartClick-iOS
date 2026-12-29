import os
import json

STRINGS_DIR = "Sources/SmartClickCore/Resources"

EXTRA_EN = {
    "swipe_to_navigate": "Swipe to Navigate · Tap to Select",
    "copy_logs": "Copy Logs",
    "clear_logs": "Clear Logs",
    "activity_logs": "Activity Logs (No tokens recorded)",
    "no_connection_logs": "No connection logs yet.",
    "connection_logs_title": "Connection Logs",
    "help": "Help & Support",
    "notice": "Notice",
    "ok_btn": "OK",
    "cancel": "Cancel",
    "feedback": "Feedback",
    "add_tv": "Add TV",
    "no_saved_tv": "No saved TVs. Tap + to add one."
}

EXTRA_VI = {
    "swipe_to_navigate": "Vuốt để điều hướng · Chạm để chọn",
    "copy_logs": "Sao chép nhật ký",
    "clear_logs": "Xóa nhật ký",
    "activity_logs": "Nhật ký hoạt động (Không lưu token)",
    "no_connection_logs": "Chưa có nhật ký kết nối.",
    "connection_logs_title": "Nhật ký kết nối",
    "help": "Trợ giúp & Hỗ trợ",
    "notice": "Thông báo",
    "ok_btn": "Đồng ý",
    "cancel": "Hủy",
    "feedback": "Phản hồi",
    "add_tv": "Thêm TV",
    "no_saved_tv": "Chưa có TV nào được lưu. Nhấn + để thêm."
}

LANG_CODES = ["en", "vi", "ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt-BR", "ru", "th", "tr", "zh-CN"]

def main():
    for code in LANG_CODES:
        res_name = code.replace("-", "_")
        filename = f"{res_name}.json"
        path = os.path.join(STRINGS_DIR, filename)
        if os.path.exists(path):
            with open(path, 'r', encoding='utf-8') as f:
                data = json.load(f)
            if isinstance(data, dict):
                if code == "vi":
                    data.update(EXTRA_VI)
                else:
                    data.update(EXTRA_EN)
                with open(path, 'w', encoding='utf-8') as f:
                    json.dump(data, f, ensure_ascii=False, indent=2)
                print(f"Updated {filename}")

if __name__ == "__main__":
    main()
