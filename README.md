# 2048 Drop & Merge (Flutter)

Game 2048 kết hợp lối chơi xếp hình khối rơi (Falling 2048), xây dựng bằng Flutter theo đặc tả trong [REQUIREMENTS.md](REQUIREMENTS.md).

## Tính năng đã cài đặt
- Lưới dọc `5 × 8`, khối tự động rơi theo trọng lực (bắt đầu nhẹ nhàng ở `1350 ms/ô`, tăng tốc mượt khi **lên Level** hoặc **đạt số Max mới** `16, 32, 64...`) + **Next Tile Preview** + **Ghost Piece**.
- Điều khiển chạm/vuốt trên iOS & phím mũi tên / `WASD` / `Space` trên Desktop.
- Gộp khối liền kề + **Chuỗi phản ứng dây chuyền (Cascade Combo)** nhân điểm (`v_mới × comboStep`).
- **Tự động xóa khối nhỏ nhất theo mốc** (`512` xóa `2`, `1024` xóa `4`, `2048` xóa `8`, `4096` xóa `16`...) kèm cập nhật Spawn Pool.
- Hỗ trợ trong game: **Undo**, **Swap** (đổi 2 khối trên bàn cờ), **Hammer** (xóa 1 khối), **Hold/Swap Next** (chạm ô `NEXT`), **Pause** (tự tạm dừng khi app xuống nền).
- **High Score (Bảng xếp hạng Top 10)**, **Màn hình Cài đặt** (bật/tắt phản hồi rung khi gộp lớn, nhạc nền, âm thanh gameplay) và bộ icon nút hỗ trợ thiết kế riêng.

## Cách build file `.ipa` cho iOS (từ Windows)
Vì build `.ipa` yêu cầu macOS + Xcode, repo đã cấu hình sẵn GitHub Actions tại `.github/workflows/build-ios-ipa.yml`:

1. Đẩy source code này lên một repository GitHub của bạn (`main` hoặc `master`).
2. Vào tab **Actions** trên GitHub $\rightarrow$ chọn workflow **Build iOS IPA** (tự chạy khi push, hoặc bấm **Run workflow**).
3. Khi job chạy xong, tải artifact **`Game-2048-iOS-IPA`** (chứa file `Game-2048-unsigned.ipa`).
4. Cài đặt file `.ipa` lên iPhone bằng **Sideloadly** hoặc **AltStore** (hoặc ký lại bằng tài khoản Apple Developer nếu phân phối qua TestFlight/App Store).
