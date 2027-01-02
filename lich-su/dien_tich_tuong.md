# dien_tich_tuong – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

dien_tich_tuong.rb v3 (2026-12-21): LỖI [Phúc] báo v2 quét cả nhà máy/cây và dùng chữ 2D. QUY TẮC: chú thích 'tường' chỉ áp cho đúng loại vật Phúc nêu (tấm trong suốt có chữ tên), KHÔNG có cách dự phòng quét hết; chú thích diện tích = chữ 3D (add_3d_text) dưới chữ tên, không dùng Text 2D/Dimension rải khắp. Luôn kèm file xoá chú thích. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4 (2026-12-21): tên tấm = Phúc đặt (thuộc tính mô hình) > tên group > nhận dạng chữ 3D (đoán, chưa hiệu chỉnh) > ?k; tấm cùng diện tích+độ dày ghép cặp. Không ghi attribute vào tường. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4.1 (2026-12-21): LỖI [Phúc] báo: đặt tên phóng tới kính bình thường (0.00 m2). Tấm không đo được/< 0,3 m2 bị loại trước khi hỏi; luôn chọn tô sáng tấm đang hỏi. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4.2 (2026-12-21): [Phúc] 'tự kiểm lại': B2 ra 18,23 thay vì 10,02 (chênh = 8,21 = một tấm khác, SUY LUẬN: group chứa tấm rời). Đo theo khối rời (khoi_roi), chỉ lấy khối lớn nhất; sửa hướng chữ khi chữ tên lật gương. QUY TẮC: mọi số đo diện tích phải đối chiếu số Phúc tự đo trên ảnh (B1 12,96 khớp). CHƯA chạy trên SketchUp thật.
