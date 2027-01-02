# MauThanhCongCu – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

MauThanhCongCu v1.0.0 + khung v1.15.0 (2026-12-13): [Phúc] tick thanh plugin muốn hiện, lưu/cập nhật template, sang máy khác bấm là ra. Template là JSON tên thanh trong <kho PluginSketchUp>/mau_thanh_cong_cu (chưa có kho: AppData), có xuất/nạp file. Thanh đã bỏ tick bị ẩn lại mỗi lần mở SketchUp. CHƯA chạy trên SketchUp thật.

Đồng bộ template (bộ v1.18.0, 2026-12-13): [Phúc] muốn lưu xong bấm một nút là lên GitHub. tools/MauThanhCongCu/dong_bo.rb gọi git chính thức (Git for Windows hoặc git kèm GitHub Desktop), đăng nhập qua Git Credential Manager; KHÔNG nhúng token vào tool, không force push, chỉ đẩy thư mục mau_thanh_cong_cu vào kho RIÊNG TƯ. Thay ghi chú v1.7.0 'CHƯA làm gửi ngược lên GitHub'. Đã thử bằng Ruby + git thật với kho giả trên Linux, CHƯA chạy trên Windows/SketchUp thật.
