import os
import json

STRINGS_DIR = "Sources/SmartClickCore/Resources"

EXTRA_EN = {
    "annual_pass": "Annual Pass",
    "disconnected": "Disconnected",
    "input_mode": "Input Mode",
    "lifetime_access": "Lifetime Access",
    "not_supported": "Not supported yet",
    "premium_required": "Free tier allows only 1 saved TV. Upgrade to Premium for unlimited TVs.",
    "weekly_pass": "Weekly Pass",
    "swipe_to_navigate": "Swipe to Navigate · Tap to Select",
    "copy_logs": "Copy Logs",
    "clear_logs": "Clear Logs",
    "activity_logs": "Activity Logs (No tokens recorded)",
    "no_connection_logs": "No connection logs yet.",
    "connection_logs_title": "Connection Logs",
    "connection_logs": "Connection Logs",
    "select": "Select",
    "step_same_wifi": "Ensure your iPhone and Smart TV are connected to the same Wi-Fi network.",
    "step_local_network": "Allow Local Network permission in iPhone Settings > SmartClick.",
    "step_discover_or_ip": "Use automatic TV discovery or enter TV IP address.",
    "samsung_instructions": "Press 'Allow' on your Samsung TV screen when prompted.",
    "lg_instructions": "Accept the connection request on your LG TV.",
    "roku_instructions": "Enable Settings > System > Advanced system settings > Control by mobile apps > Enabled.",
    "troubleshooting_title": "Cannot Connect?",
    "troubleshooting_items": "• Ensure TV is powered on\n• Do not use guest Wi-Fi networks\n• Disable VPN on iPhone\n• Re-check TV IP address\n• Send Connection Logs for support",
    "feedback_empty_error": "Please enter your feedback message.",
    "type_query_button": "Type '%@'",
    "select_search_box_prompt": "Please select the search box on your TV first.",
    "search_unsupported_samsung": "Samsung TV does not support app launch and search via voice yet. Heard: '%@'",
    "cmd_status_sent": "Sent",
    "cmd_status_unsupported": "Not supported",
    "cmd_status_failed": "Failed",
    "cmd_desc_volume_up": "Volume Up",
    "cmd_desc_volume_down": "Volume Down",
    "cmd_desc_mute": "Mute",
    "cmd_desc_home": "Home",
    "cmd_desc_channel_up": "Channel Up",
    "cmd_desc_channel_down": "Channel Down",
    "cmd_desc_open_app": "Open App: %@",
    "cmd_desc_open_app_search": "Open %@ & Search: %@",
    "cmd_desc_search": "Search: %@",
    "cmd_desc_command": "Command: %@",
    "done": "Done",
    "price_weekly": "$1.99 / week",
    "price_annual": "$19.99 / year",
    "price_lifetime": "$49.99 once",
    "weekly_desc": "Billed weekly, cancel anytime",
    "billing_not_supported_release": "Billing is not supported yet",
    "subscribe_weekly": "Subscribe Weekly",
    "subscribe_annual": "Subscribe Annual",
    "get_lifetime_access": "Get Lifetime Access",
    "continue_with_apple": "Continue with Apple",
    "mode_sign_in": "Sign In",
    "mode_sign_up": "Sign Up",
    "mode_forgot_password": "Forgot Password?",
    "send_reset_link": "Send Reset Link",
    "help": "Help & Support",
    "notice": "Notice",
    "ok_btn": "OK",
    "cancel": "Cancel",
    "feedback": "Feedback",
    "add_tv": "Add TV",
    "no_saved_tv": "No saved TVs. Tap + to add one.",
    "my_tv_channels": "My TV Channels",
    "add_channel": "Add Channel",
    "channel_name": "Channel Name",
    "channel_number": "Channel Number",
    "no_saved_channels": "No saved channels yet.",
    "invalid_channel_input": "Invalid channel name or number.",
    "channel_not_configured": "Channel not configured",
    "cmd_desc_open_channel": "Open Channel: %@"
}

EXTRA_VI = {
    "annual_pass": "Gói Hằng Năm",
    "disconnected": "Đã ngắt kết nối",
    "input_mode": "Chế độ nhập",
    "lifetime_access": "Truy cập Vĩnh viễn",
    "not_supported": "Tính năng chưa hỗ trợ",
    "premium_required": "Tài khoản miễn phí chỉ lưu tối đa 1 TV. Nâng cấp Premium để thêm TV.",
    "weekly_pass": "Gói Hằng Tuần",
    "swipe_to_navigate": "Vuốt để điều hướng · Chạm để chọn",
    "copy_logs": "Sao chép nhật ký",
    "clear_logs": "Xóa nhật ký",
    "activity_logs": "Nhật ký hoạt động (Không lưu token)",
    "no_connection_logs": "Chưa có nhật ký kết nối.",
    "connection_logs_title": "Nhật ký kết nối",
    "connection_logs": "Nhật ký kết nối",
    "select": "Chọn",
    "step_same_wifi": "Đảm bảo iPhone và Smart TV kết nối cùng mạng Wi-Fi.",
    "step_local_network": "Cho phép quyền Mạng cục bộ trong Cài đặt iPhone > SmartClick.",
    "step_discover_or_ip": "Dùng tìm TV tự động hoặc nhập địa chỉ IP của TV.",
    "samsung_instructions": "Bấm Allow trên màn hình TV Samsung khi có thông báo.",
    "lg_instructions": "Chấp nhận yêu cầu kết nối trên màn hình TV LG.",
    "roku_instructions": "Bật Settings > System > Advanced system settings > Control by mobile apps > Enabled.",
    "troubleshooting_title": "Không kết nối được?",
    "troubleshooting_items": "• TV đang bật\n• Không dùng Wi-Fi khách\n• Tắt VPN trên iPhone\n• Kiểm tra lại IP\n• Gửi Nhật ký kết nối",
    "feedback_empty_error": "Vui lòng nhập nội dung.",
    "type_query_button": "Gõ '%@'",
    "select_search_box_prompt": "Vui lòng chọn ô tìm kiếm trên TV trước.",
    "search_unsupported_samsung": "TV Samsung chưa hỗ trợ mở app và tìm kiếm qua giọng nói. Đã nghe: '%@'",
    "cmd_status_sent": "Đã gửi",
    "cmd_status_unsupported": "Chưa hỗ trợ",
    "cmd_status_failed": "Không gửi được",
    "cmd_desc_volume_up": "Tăng âm lượng",
    "cmd_desc_volume_down": "Giảm âm lượng",
    "cmd_desc_mute": "Tắt tiếng",
    "cmd_desc_home": "Trang chủ",
    "cmd_desc_channel_up": "Tăng kênh",
    "cmd_desc_channel_down": "Giảm kênh",
    "cmd_desc_open_app": "Mở ứng dụng: %@",
    "cmd_desc_open_app_search": "Mở %@ & Tìm: %@",
    "cmd_desc_search": "Tìm kiếm: %@",
    "cmd_desc_command": "Lệnh: %@",
    "done": "Xong",
    "price_weekly": "$1.99 / tuần",
    "price_annual": "$19.99 / năm",
    "price_lifetime": "$49.99 / một lần",
    "weekly_desc": "Thanh toán theo tuần, hủy bất cứ lúc nào",
    "billing_not_supported_release": "Chưa hỗ trợ thanh toán",
    "subscribe_weekly": "Đăng ký gói tuần",
    "subscribe_annual": "Đăng ký gói năm",
    "get_lifetime_access": "Mua gói vĩnh viễn",
    "continue_with_apple": "Tiếp tục với Apple",
    "mode_sign_in": "Đăng nhập",
    "mode_sign_up": "Đăng ký",
    "mode_forgot_password": "Quên mật khẩu?",
    "send_reset_link": "Gửi liên kết đặt lại",
    "help": "Trợ giúp & Hỗ trợ",
    "notice": "Thông báo",
    "ok_btn": "Đồng ý",
    "cancel": "Hủy",
    "feedback": "Phản hồi",
    "add_tv": "Thêm TV",
    "no_saved_tv": "Chưa có TV nào được lưu. Nhấn + để thêm.",
    "my_tv_channels": "Kênh TV của tôi",
    "add_channel": "Thêm kênh",
    "channel_name": "Tên kênh",
    "channel_number": "Số kênh",
    "no_saved_channels": "Chưa có kênh nào.",
    "invalid_channel_input": "Tên kênh rỗng hoặc số không hợp lệ.",
    "channel_not_configured": "chưa khai số kênh",
    "cmd_desc_open_channel": "Mở kênh: %@"
}

LANG_CODES = ["en", "vi", "ar", "de", "es", "fr", "hi", "id", "it", "ja", "ko", "nl", "pl", "pt_BR", "ru", "th", "tr", "zh_CN"]

def main():
    for code in LANG_CODES:
        filename = f"{code}.json"
        path = os.path.join(STRINGS_DIR, filename)
        if os.path.exists(path):
            with open(path, 'r', encoding='utf-8') as f:
                data = json.load(f)
            if isinstance(data, dict):
                extras = EXTRA_VI if code == "vi" else EXTRA_EN
                for k, v in extras.items():
                    if k not in data:
                        data[k] = v
                with open(path, 'w', encoding='utf-8') as f:
                    json.dump(data, f, ensure_ascii=False, indent=2)
                print(f"Added missing keys to {filename}")

if __name__ == "__main__":
    main()
