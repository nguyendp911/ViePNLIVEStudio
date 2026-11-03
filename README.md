# ViePn Wall-AI · Premium Finance

Ứng dụng iOS quản lý thu chi, ví tiền, ngân sách, cùng nhân vật 3D **RUBIK**.

## Nâng cấp giao diện

- Dashboard mới: thẻ tổng số dư gradient, thống kê theo tuần / tháng / năm, nhóm chi tiêu và ngân sách.
- Bộ giao diện riêng DesignSystem với màu xanh mint, xanh đen, card đồng nhất.
- Giao diện nhập giao dịch và tìm kiếm lịch sử được thiết kế lại.
- Robot 3D RUBIK: trình nạp **GLB 2.0** trực tiếp sang SceneKit, không vẽ lại lưới của robot.

## RUBIK 3D gốc đã được đưa vào repository

- Tệp người dùng cung cấp: `07-rubik-ai-3d(1).glb` (1.346.416 byte).
- Tệp lưu tại `Assets/RubikOriginal.glb.gz`, nén GZIP không mất dữ liệu.
- SHA-256 GLB sau giải nén: `f05d81aa1049a7305afbadd5d5476e47b95ac097715d6a27d97aa1ea42189fb4`.
- Cả hai workflow build IPA đều tự giải nén thành `ViePnWallAI/Resources/RubikOriginal.glb` trước `xcodegen generate`.
- `RubikRobot.swift` đọc GLB có sẵn trong bundle iOS, giữ nguyên các mesh, màu và vật liệu từ nguồn. Hiệu ứng cảm xúc Dễ / Vừa / Khó hiển thị kết hợp với robot.

Không cần tự upload tệp 3D nữa. Tệp tài nguyên được đóng vào IPA khi workflow build thành công.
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
