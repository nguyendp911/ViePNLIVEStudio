# ViePn Wall-AI

Ứng dụng iOS quản lý thu chi và nhiều ví, có robot 3D RUBIK đánh giá chi tiêu theo ba mức Dễ / Vừa / Khó.

## Chức năng bản đầu

- SwiftUI iOS 17+, SwiftData lưu dữ liệu trên iPhone.
- Tạo ví, số dư đầu kỳ, thu/chi/chuyển ví và lịch sử giao dịch.
- Ngân sách theo danh mục, biểu đồ thu chi tháng, tìm kiếm và xóa giao dịch.
- Robot RUBIK dựng bằng SceneKit 3D, bay lơ lửng, đổi sắc mắt và biểu cảm.
- Đánh giá theo tỷ lệ số dư / hạn mức ngân sách. Giao dịch mức Khó sẽ yêu cầu xác nhận.
- RUBIK đọc tiếng Việt và trả lời câu hỏi cơ bản offline.

Lưu ý: MVP hiện có bộ phân tích quy tắc và hội thoại offline. Chưa tích hợp LLM thực sự, chưa OCR hóa đơn, chưa đồng bộ iCloud và chưa kết nối ngân hàng.

## Build IPA trên GitHub

1. Mở tab Actions tại https://github.com/nguyendp911/rubik-wall/actions
2. Chọn workflow Build iOS IPA → Run workflow.
3. Khi workflow thành công, bấm vào run → Artifacts → ViePnWallAI-unsigned-IPA.
4. Mỗi lần push vào main cũng sẽ tự động build.

**IPA unsigned chưa thể cài lên iPhone.** Đây là bản đóng gói để kiểm tra Xcode biên dịch thành công. Để cài lên iPhone ở xa cần chứng chỉ Apple và profile ký hợp lệ (Ad Hoc, TestFlight hoặc phương thức phân phối phù hợp).

## Mã nguồn và build trên Windows

Có thể sửa code trên Windows bằng VS Code và đẩy lên GitHub. Runner macOS của GitHub sẽ tự cài XcodeGen, tạo project Xcode từ project.yml, chạy xcodebuild và tải IPA thành artifact. Không cần cài Xcode trên Windows.

## Cấu trúc

- ViePnWallAI/App.swift – entry point và tab điều hướng
- ViePnWallAI/Models.swift – SwiftData Wallet/LedgerRecord/Budget
- ViePnWallAI/FinancialBrain.swift – tính số dư, ngân sách, logic Dễ/Vừa/Khó và phản hồi offline
- ViePnWallAI/RubikRobot.swift – robot 3D và giọng nói tiếng Việt
- ViePnWallAI/Screens – màn hình Dashboard, giao dịch, ví, ngân sách, chat
- project.yml – XcodeGen project
- .github/workflows/ios-ipa.yml – GitHub Actions build unsigned IPA

## Bảo mật

Không thêm API key, file .p12 hay Apple provisioning profile vào mã nguồn. Bản MVP lưu dữ liệu trong bộ lưu trữ ứng dụng trên máy và không gửi dữ liệu đến AI bên ngoài.

## Việc cần làm tiếp

- Chạy và sửa lỗi nếu GitHub Actions phát hiện lỗi tương thích SDK.
- Thiết lập workflow ký IPA với Apple Developer Program.
- Nâng cấp RUBIK sử dụng AI Gateway, phân loại ngôn ngữ tự nhiên và OCR.
- Kiểm thử các trường hợp thu/chi/đổi ví và các màn hình.
