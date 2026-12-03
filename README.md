# ViePN Piano Premium 2.0 — iOS 16+

Ứng dụng học piano và chơi đàn cảm ứng, SwiftUI + UIKit + AVFoundation. Tất cả chức năng hiện có được mở khóa, không quảng cáo, không mua trong ứng dụng.

## Giáo trình và studio
49 bài từ cơ bản đến nâng cao: gam trưởng/thứ hòa thanh, luyện ngón, hợp âm, đọc cao độ, nhịp, đệm và jazz. Bàn phím đa điểm, sustain, 5 preset GM, độ vang, velocity, nốt rơi, khuông Sol/Fa, nghe mẫu, chấm điểm, metronome, thu sự kiện MIDI và xuất SMF, lưu tiến độ.

## Build
Bundle ID giữ từ app cũ: vn.viepn.wallai. Build number 7, version 2.0.0.
Chạy bash Scripts/prepare-assets.sh, brew install xcodegen, xcodegen generate, mở ViePNPiano.xcodeproj. Workflow tự build IPA unsigned khi push main. Cần ký IPA hợp lệ để cài trên iPhone.
Ngân hàng âm thanh TimGM6mb là GPL-2; script tải từ Debian, xác minh SHA-256 và kèm bản quyền. Đây là GM SoundFont, không phải concert grand nhiều lớp lực đánh. App icon và click được tạo bằng script khi build. Chạy bash Tests/check-core.sh để kiểm tra giáo trình và xuất MIDI.

## Giới hạn
Chưa có nhận diện nốt từ microphone, USB/Bluetooth MIDI hay MusicXML, chưa có mẫu grand piano nhiều lớp. Khuông nhạc là công cụ đọc cao độ, không phải hệ thống khắc nhạc hoàn chỉnh. Nốt rơi chuyển động lúc nghe mẫu. Chưa kiểm thử trên iPhone thật.
