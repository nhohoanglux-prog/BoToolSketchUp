# XuatDAE – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

XuatDAE v1.0.0: model.export với selectionset_only (khoá theo ruby.sketchup.com/file.exporter_options.html), CHƯA chạy thật.

XuatDAE v1.1.0 (2026-12-07): người dùng báo 'SketchUp không xuất được file DAE' (ảnh, file có 4 chữ số ngày trong tên + tiếng Việt). Nguyên nhân CHƯA rõ; suy luận: tuỳ chọn export không hợp SketchUp 2021 hoặc đường dẫn có dấu. Thêm chuỗi thử 4 cách + báo cách dùng. CHƯA chạy trên SketchUp thật.

XuatDAE v1.1.1 + MatBangXien v1.7.1 (2026-12-07): người dùng thấy hộp thoại lỗi DAE hiện 2 lần. SUY LUẬN (lỗi SketchUp đã biết): UI.start_timer(repeat=false) có thể bị gọi lại khi trong callback mở UI.messagebox -> luôn `tid = UI.start_timer(..){ UI.stop_timer(tid); ... }` và khoá @busy khi callback có hộp thoại. Chưa sửa các tool khác (TuLuu, ChayFileRb, GiamLag, DoVatLieu) vì chưa thấy báo lặp. CHƯA chạy trên SketchUp thật.

XuatDAE v1.2.0 + LuuGiaoDien v1.2.2 (2026-12-07): người dùng nói 'gửi claude là thuộc trong tool dae luôn, đừng cho chung với template'. HIỂU (suy luận, chưa hỏi lại): nút xuất file chữ cho Claude đọc (DocBoiClaude_<giờ>.txt) chuyển sang tool XuatDAE (hộp Có/Không khi bấm tool); LuuGiaoDien chỉ còn lưu/nạp template. XuatDAE nạp LuuGiaoDien/main.rb để dùng year/reg_key/read_reg/filter_reg/json_files/root_dir (nếu LuuGiaoDien đã loại hẳn thì phần này lỗi). CHƯA chạy trên SketchUp thật.

XuatDAE v1.3.0 (2026-12-08): người dùng báo đã có file .dae nhưng thanh trạng thái vẫn 'Đang xuất DAE', SketchUp đứng, phải tắt app. Nguyên nhân CHƯA xác định; suy luận: (a) model.export trả false dù đã ghi file nên tool xuất lại tới 4 lần, (b) hộp 'Đã xuất' bị khuất, (c) model.export không trả về. Sửa (a), (b); với (c) đọc %TEMP%\PhucXuatDAE\nhatky.txt (dòng 'bắt đầu' không có 'xong'). CHƯA chạy trên SketchUp thật.
