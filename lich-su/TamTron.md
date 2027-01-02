# TamTron – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

TamTron v1.0.0 (2026-12-12): người dùng xin tool xác định tâm đường tròn. HIỂU (suy luận): đánh dấu tâm của đường tròn đang chọn để bắt điểm. Tính tâm từ các đỉnh (không dùng ArcCurve#center), lệch quá 0,5% bán kính thì coi là không tròn; hình chữ nhật/đa giác đều cũng ra tâm. Thử Ruby + mock, CHƯA chạy trên SketchUp thật.

TamTron v1.0.2 (2026-12-12): người dùng chạy thật, mặt tròn bị hai đường cắt ngang báo "không tìm được". SUY LUẬN: đỉnh chỗ cắt nằm giữa đoạn, lệch quá 0,5%. Thêm circle_most (đồng thuận, ≥8 đỉnh và ≥60%). Thử trên viền mặt thật trong DAE của họ + mô phỏng bị cắt; CHƯA xác nhận trên SketchUp thật.

TamTron v1.0.3 (2026-12-12): người dùng muốn tâm khối tường tròn; bản 1.0.2 trượt với vành 2 vòng nối nhau (thử Ruby), thêm ring(). CHƯA chạy trên SketchUp thật.

TamTron v1.0.4 (2026-12-12): người dùng chạy thật trên đĩa 1388 cạnh báo không tìm được (SUY LUẬN: nét bên trong làm sai). Thêm outer(): bao lồi + đường tròn phải ôm trọn mọi điểm. CHƯA xác nhận trên SketchUp thật.
