# Ứng dụng Cờ Tướng Offline (Android / Flutter)

## Tính năng
- Chơi Cờ Tướng 100% offline trên điện thoại Android.
- 3 cấp độ AI: **Bình thường**, **Khó**, **Rất khó** (thuật toán Minimax + Alpha-Beta chạy đa luồng).
- Đầy đủ luật Cờ Tướng: chiếu tướng, chống tướng đối mặt, gợi ý nước đi hợp lệ, đi lại (Undo), ván mới.

## Cách xuất file APK trên GitHub Actions (không cần cài phần mềm trên máy tính)
1. Giải nén file `xiangqi_offline_app.zip`.
2. Tạo Repository mới trên GitHub và tải toàn bộ các file/thư mục bên trong lên (gồm `lib`, `.github`, `pubspec.yaml`).
3. Vào tab **Actions** -> chọn **Build Xiangqi APK** -> bấm **Run workflow**.
4. Đợi khoảng 3 phút cho hiện dấu tích xanh, kéo xuống mục **Artifacts** để tải `app-co-tuong-offline` về giải nén lấy `app-release.apk` và cài lên điện thoại Android.
