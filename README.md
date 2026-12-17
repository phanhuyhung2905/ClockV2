# Clock v2 — iOS Liquid Glass Focus & Study App

Ứng dụng iOS thuần **SwiftUI** thiết kế theo phong cách **Liquid Glass** hiện đại, xây dựng đầy đủ từ A–Z cho iPhone (`iOS 17.0+`).

## Tính năng chính
1. **Giao diện Liquid Glass hiện đại + Logo riêng**:
   - Thanh menu nổi Liquid Glass 5 tab (`25-5`, `Âm & Loa`, `PiP`, `Chuỗi`, `Menu`).
   - Logo ứng dụng và biểu tượng thương hiệu lấy trực tiếp từ `taoanhdep_logo_block_13399.jpeg`.
2. **Báo thức học 25-5 nâng cao**:
   - Mặc định học 25 phút – nghỉ 5 phút lặp chu kỳ liên tục, tùy chỉnh linh hoạt số phút học (1–180p), số phút nghỉ (1–60p), số chu kỳ (1–20 hoặc vô hạn ∞), mẫu nhanh (`25-5`, `50-10`, `45-15`, `15-3`), hẹn giờ bắt đầu học.
   - Hoạt động chính xác cả khi khóa màn hình hoặc chạy nền nhờ `Date`-based timer + Local Notification.
3. **Âm báo tùy chỉnh & Tab chỉnh âm lượng báo thức**:
   - Tải tệp âm thanh cá nhân (`.mp3`, `.m4a`, `.wav`, `.aiff`) trực tiếp từ ứng dụng **Tệp (Files)** trên iPhone.
   - Sẵn 3 âm chuông chất lượng cao (`Crystal Chime`, `Zen Bell`, `Cyber Pulse`), chọn riêng cho pha Học & Nghỉ.
   - Thanh chỉnh âm lượng chuông báo (0–100%), sóng âm trực quan, thanh loa hệ thống iPhone, chế độ tăng dần âm lượng (Fade-in), lặp chuông và rung Haptic.
4. **Mở PiP nhanh (Cửa sổ phụ nổi)**:
   - Dùng `AVPictureInPictureController` chuẩn Apple iOS thu nhỏ đồng hồ `Clock v2` thành cửa sổ nổi đè lên mọi app bạn chọn (YouTube, TikTok, Safari, Notion, Spotify, Zalo, ChatGPT, Ghi chú hoặc tự thêm app/link).
   - Kèm trình duyệt web/video hỗ trợ PiP ngay trong app.
5. **Tổng thời gian Học – Nghỉ & Chuỗi Streak (3 – 10 – 30 – 300 ngày)**:
   - Tính chính xác tổng thời gian học và nghỉ ngay từ lúc bật bộ đếm (Hôm nay & Toàn thời gian + Biểu đồ 7 ngày).
   - Ghi nhận chuỗi ngày liên tiếp (Streak). Khi chạm mốc **3 – 10 – 30 – 300 ngày** (hoặc bấm xem trước trong tab Chuỗi), app tự tạo **Thẻ Ảnh Kỷ Niệm độ phân giải cao (1080×1350 PNG)** hiển thị tổng thời gian học, tổng thời gian nghỉ, số ngày chuỗi và logo app để tải về Thư viện Ảnh hoặc chia sẻ.

---

## Cách tạo file `ClockV2.ipa` trên Windows (100% Miễn phí)

Vì hệ điều hành Windows không thể tự chạy trình biên dịch Xcode của Apple, dự án đã được cấu hình sẵn **GitHub Actions (macOS-15)** và **Codemagic** để tự động biên dịch ra file `ClockV2.ipa`.

### Cách nhanh nhất (chỉ 2 phút):
1. Tạo 1 repository trống trên [GitHub](https://github.com/new) (ví dụ tên `ClockV2`, có thể để **Public** để build miễn phí không giới hạn).
2. Mở PowerShell trong thư mục `ClockV2` và chạy:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\push_and_build_ipa.ps1
   ```
3. Dán link repository GitHub vừa tạo (VD: `https://github.com/tenban/ClockV2.git`) và đăng nhập GitHub nếu được hỏi.
4. Chờ khoảng **3–5 phút** trên trang **GitHub Actions** → bấm tải file **`ClockV2-iOS-IPA`** (giải nén ra được `ClockV2.ipa`).
5. Dùng **Sideloadly** (hoặc **AltStore / SideStore**) trên Windows để cài `ClockV2.ipa` trực tiếp vào iPhone bằng Apple ID cá nhân.
