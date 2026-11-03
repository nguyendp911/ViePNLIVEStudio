# ViePn Wall-AI · Premium Finance

Ứng dụng iOS quản lý thu chi, ví tiền, ngân sách, cùng nhân vật 3D **RUBIK**.

## Nâng cấp giao diện

- Dashboard mới: thẻ tổng số dư gradient, thống kê theo tuần / tháng / năm, nhóm chi tiêu và ngân sách.
- Bộ giao diện riêng DesignSystem với màu xanh mint, xanh đen, card đồng nhất.
- Giao diện nhập giao dịch và tìm kiếm lịch sử được thiết kế lại.
- Robot 3D RUBIK: trình nạp **GLB 2.0** trực tiếp sang SceneKit, không vẽ lại lưới của robot.

## Đưa đúng model RUBIK vào app

Tệp gốc người dùng cung cấp: \`07-rubik-ai-3d(1).glb\`.

1. Đổi tên tệp thành \`RubikOriginal.glb\`.
2. Upload tệp vào thư mục \`ViePnWallAI/Resources/\` trên repository GitHub.
3. Commit lên nhánh \`main\`.

GitHub Actions sẽ tự biên dịch lại. Khi tệp được đóng gói, ứng dụng sẽ dùng **đúng mesh và màu sắc của GLB**, không dùng nhân vật dựng giả. Nếu thiếu tệp, màn hình chỉ hiện chữ dự phòng RUBIK. Mã nguồn tải GLB đã có trong \`ViePnWallAI/RubikRobot.swift\`.

**Lưu ý:** Mã nguồn hiện đã có bộ nạp GLB và giao diện mới, nhưng tệp GLB nhị phân người dùng tải lên chưa được chuyển vào GitHub qua connector. Có thể lấy tệp trong gói model được cung cấp cùng cuộc trò chuyện.

## Chức năng bản đầu

- SwiftUI iOS 17+, SwiftData lưu dữ liệu trên thiết bị.
- Tạo nhiều ví, thu/chi/chuyển ví, lịch sử và thống kê.
- Thiết lập ngân sách theo danh mục.
- RUBIK phân tích Dễ / Vừa / Khó theo số dư và hạn mức.
- RUBIK đọc tiếng Việt qua AVSpeechSynthesizer; chatbot quy tắc offline.

**Giới hạn:** Chưa tích hợp LLM trực tuyến, OCR hóa đơn, đồng bộ iCloud hoặc ngân hàng.

## Build IPA bằng GitHub

Vào [Actions](https://github.com/nguyendp911/rubik-wall/actions), chạy workflow **Build iOS IPA** hoặc đẩy mã lên \`main\`.

Sau khi chạy thành công, tải artifact \`ViePnWallAI-unsigned-IPA\`.

IPA chưa ký không cài trực tiếp lên iPhone. Để ký bản Ad Hoc, cần chứng chỉ Apple Developer và các secrets:

- \`IOS_CERTIFICATE_BASE64\` — chứng chỉ .p12 được mã hóa Base64
- \`IOS_CERTIFICATE_PASSWORD\` — mật khẩu .p12
- \`IOS_PROFILE_BASE64\` — Ad Hoc provisioning profile Base64
- \`IOS_TEAM_ID\` — Apple Developer Team ID
- \`IOS_PROFILE_NAME\` — tên provisioning profile tương ứng \`vn.viepn.wallai\`

Sau khi cấu hình, chạy workflow **Build Signed IPA (Ad Hoc)** bằng tay. IPA Ad Hoc chỉ cài trên các máy đã đăng ký UDID trong profile.

## Cấu trúc dự án

- \`ViePnWallAI/App.swift\` — cửa sổ, điều hướng, Palette
- \`ViePnWallAI/DesignSystem.swift\` — design system Premium
- \`ViePnWallAI/FinancialBrain.swift\` — logic ngân sách, quản lý tiền và nhận xét
- \`ViePnWallAI/Models.swift\` — models SwiftData
- \`ViePnWallAI/RubikRobot.swift\` — bộ đọc GLB và cảnh 3D SceneKit
- \`ViePnWallAI/Screens\` — Dashboard, giao dịch, Ví & quỹ và chat
- \`project.yml\` — khai báo XcodeGen
- \`.github/workflows\` — build IPA chưa ký / đã ký

## Bảo mật

Không lưu khóa API hoặc chứng chỉ Apple trong repository công khai. Dữ liệu tài chính hiện chỉ lưu trên iPhone.
