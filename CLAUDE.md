# Bối cảnh & Hướng dẫn Phát triển SmartClick iOS

## 1. Bối cảnh
- **Dự án**: SmartClick iOS (`ios/SmartClick/`, repo `https://github.com/DungDevel/SmartClick-iOS`).
- **Tech Stack**: SwiftUI, SwiftPM, Swift 6, Clean Architecture / MVVM.
- **Môi trường**: Windows + WSL Ubuntu (không có Mac / Simulator trực tiếp, build/test chạy qua swift test và xtool).

## 2. Quy tắc Báo cáo & Thực thi
- Chỉ báo "xong" khi code thật sự làm việc đó, chưa làm thì ghi "chưa làm".
- Đọc file kỹ trước khi sửa. Không thêm tính năng ngoài các mục yêu cầu.
- Không hoàn tác thay đổi đã commit; trước khi báo cáo phải xem git diff và chỉ ghi những gì diff thể hiện.

## 3. Lệnh Build & Test trong WSL
```bash
wsl -d Ubuntu -- bash -lc "cd /mnt/e/smartclick/ios/SmartClick && swift test && xtool dev build"
```

## 4. Trạng thái các mục chính & Việc còn dở
- **Mục 1 (TV đã lưu và IP)**: `TvDeviceStore` là nguồn dữ liệu duy nhất, đồng bộ state/active device, cập nhật IP ở Remote, xóa TV xóa Keychain token. (Đã xong)
- **Mục 2 (Kết nối và thử lại)**: `RetryManager` và cơ chế thử lại (tối đa 5 lần khi rớt kết nối sau khi đã kết nối thành công, không thử lại khi ngắt thủ công hoặc từ chối ghép nối, bỏ qua sự kiện socket cũ). (Đã xong)
- **Mục 3 (channels.json)**: Đọc qua `Bundle.module`, test kiểm tra đủ 9 app. (Đã xong)
- **Mục 4 (Quyết định thiết kế)**: Bỏ chú thích voice commands ở Paywall, bỏ nhãn Connected và placeholder SpringField ở Settings, thêm toggle Haptic Feedback (lưu qua `@AppStorage`, rung thực tế cần thiết bị phần cứng iOS). (Đã xong)
- **Đăng nhập**: Đăng nhập mới là giao diện; khi làm thật phải có Sign in with Apple và Xóa tài khoản. (Đã ghi nhận)
- **Paywall**: Giá trong Paywall là giá tạm (temporary pricing); chưa tích hợp StoreKit. (Đã ghi nhận)
- **Roku / ECP**: Roku chưa thử TV thật; cần leader duyệt chính sách ECP.
- **Quản lý tài khoản**: Nút "Xóa tài khoản" (Delete Account) đã tạm ẩn do chưa có đăng nhập tài khoản thật — bắt buộc phải triển khai lại khi có đăng nhập thật. (Đã ghi nhận)
- **Việc còn dở / Nợ kỹ thuật**:
  - Voice Search hiển thị "Sắp hỗ trợ" (giữ nguyên theo yêu cầu). Cast ảnh và video đã viết, chưa thử trên TV thật.
  - Sony Bravia: Tích hợp qua IRCC-IP với Pre-Shared Key (PSK) và tính năng mở ứng dụng (appControl). Chưa thử TV thật.
  - Vizio SmartCast: Tích hợp qua API HTTPS (cổng 7345/9000) với xác thực Token/PIN và mở ứng dụng (app/launch). Chưa thử TV thật.
  - Android TV: Đã viết phần lõi điều khiển Remote v2 và giao diện ghép nối/điều khiển; chưa thử trên TV thật.
  - Panasonic Viera (Đời không mã hóa): Đã viết phần lõi NRC, mở app, discovery và tích hợp giao diện; chưa thử trên TV thật.
  - Philips JointSpace (Đời cũ v1): Đã viết phần lõi điều khiển, discovery và tích hợp giao diện; chưa thử trên TV thật.
  - Tự tìm TV (Discovery): Đã hỗ trợ phát hiện Samsung, Roku, Sony, Vizio, Android TV, Panasonic, Philips, LG cùng thứ tự ưu tiên; chưa thử trên TV thật.
- Trước khi sửa file, xem git log; không hoàn tác các commit sửa tay (đã từng ghi đè cleanQuery và kiểm tra phủ định).
