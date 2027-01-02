# DoVatLieu – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

DoVatLieu v1.0.0 (2026-12-05): người dùng muốn áp 1 vật liệu cho toàn bộ vật chọn/mô hình có nhiều group, component. Gán face.material (+back), instance.material; chia đợt 3000 mặt. CHƯA chạy trên SketchUp thật.

LỖI người dùng báo (2026-12-05): các phương án là bản copy, đổ vật liệu 1 cái đổi cả 4. Sửa: phuc_botool/tach_rieng.rb (chỉ make_unique definition còn dùng ngoài vùng chọn); DoVatLieu v1.1.0 mặc định bật, HuongVan v1.2.0 luôn tách. Tool đổi vật liệu mới phải dùng TachRieng. CHƯA chạy trên SketchUp thật.

DoVatLieu v1.2.0 (2026-12-05): người dùng thấy tìm tên vật liệu lâu -> Dropper (hút mặt đang nhìn, thừa hưởng vật liệu group). CHƯA chạy trên SketchUp thật.

DoVatLieu v1.3.0 (2026-12-05): thêm ô tìm vật liệu không dấu. Đã thử Chromium, CHƯA chạy trên SketchUp thật.

DoVatLieu v1.4.0 (2026-12-05): thêm vật liệu dùng gần đây (write_default base64, tối đa 8 hiện). CHƯA chạy trên SketchUp thật.

DoVatLieu v1.5.0 (2026-12-07): người dùng thấy tên vật liệu (Material125...) không biết màu gì -> danh sách tự vẽ, mỗi dòng có ô màu (m.color, vật liệu có ảnh vân là màu trung bình, dấu ▦). Thêm Thư viện mẫu PRESETS (Thép, Phun sơn, Phun hạt màu, Màu; hex ước lượng bằng mắt từ ảnh mô hình, chỉ có màu, CHƯA có ảnh vân hạt): make_preset không ghi đè vật liệu đã có. Đã thử Ruby mock + kiểm cú pháp JS, CHƯA chạy trên SketchUp thật, CHƯA chụp được giao diện (Chromium treo). v1.6.0 ĐÃ LÀM: nhận diện hình người (tên nguoi/people/person/man/woman, hoặc component quay về camera cao 1,0–2,2 m = suy luận) rồi đổ màu riêng; collect() có tag :faces/:pfaces, person? kiểm tên trước rồi mới kiểm kích thước (cửa cao 2,1 m không bị nhầm trong mock). Đã thử Ruby mock, CHƯA chạy trên SketchUp thật; người dùng chưa xác nhận nhận diện đúng với người trong mô hình của họ.

DoVatLieu v1.7.0 (2026-12-07): người dùng chê ô xem trước chỉ là màu phẳng, muốn thấy map thật; ảnh v1.5.0–1.6.0 còn bị sọc chéo che màu (lỗi CSS, đã bỏ). Dùng Material#write_thumbnail(path, 96) (SketchUp 2018+) ghi vào MỘT file tạm Dir.tmpdir/PhucDoVatLieu_thumb.png (ghi đè, không xoá), đọc base64, gửi js thumbs() từng đợt 10, cache theo tên (nút Làm mới xoá cache). Đã thử Ruby mock; CHƯA chạy trên SketchUp thật (chưa chắc write_thumbnail cho ra ảnh có map đúng). Lỗi thì giữ ô màu trung bình.

DoVatLieu v1.8.0 (2026-12-07): người dùng gửi ảnh vân "đất nung đỏ (Terracotta / Red Clay)" muốn thêm làm vật liệu. PRESETS cho phép phần tử thứ 3 = tên file trong tools/DoVatLieu/map/<tên>.jpg (+ <tên>_s.jpg 96 px làm ảnh chip); make_preset gán mat.texture rồi texture.size = 0,8 m (lỗi thì giữ màu). Muốn thêm map khác: bỏ jpg 512 px + bản _s vào map/ và thêm dòng vào PRESETS. Đã thử Ruby mock, CHƯA chạy trên SketchUp thật (texture.size= chưa chắc có trong SketchUp 2021).

DoVatLieu v1.9.0 (2026-12-07): LỖI người dùng báo: bật nhận diện người, đổ xong cả file thành MỘT vật liệu khác (vì vật liệu chính vẫn đổ cho mọi thứ còn lại, đúng thiết kế nhưng không phải ý họ) và KHÔNG UNDO ĐƯỢC (nguyên nhân CHƯA rõ; nghi: guard gọi abort_operation khi không có thao tác mở, hoặc thao tác lớn chạy qua nhiều nhịp timer). Sửa: only_people (chỉ giữ pfaces/pobjects), abort_if_open với cờ @op_open, backup() = model.save_copy vào <tên>_TruocKhiDo/TruocKhiDo.skp trước mỗi lần đổ (ghi đè lần trước). Hỏi người dùng: lỗi cụ thể, Undo xám hay không làm gì, đã lưu chưa (chưa trả lời). CHƯA chạy trên SketchUp thật.

DoVatLieu v1.10.0 (2026-12-07): người dùng xin thêm vật liệu kính mica. PRESETS phần tử thứ 4 = alpha; nhóm 'Kính / Mica' 10 mẫu, màu + alpha là ước lượng thông dụng của mình (không tra nguồn). Chưa có map ảnh. CHƯA chạy trên SketchUp thật (ô xem trước của vật liệu trong suốt chưa kiểm).
