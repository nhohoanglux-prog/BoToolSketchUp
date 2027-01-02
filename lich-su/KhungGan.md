# KhungGan – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

KhungGan v1.0.0 (2026-12-17): [Phúc] khung gân gỗ như ván khuôn (ảnh), bấm/chọn mặt tường; cây chống kéo từng đường đến khi Esc. Đã hỏi: như ảnh, 50x100 cách 600, chọn nhiều mặt hoặc từng mặt, dải xanh trong ảnh chỉ minh hoạ. Cấu tạo thanh ngang áp mặt + thanh đứng ngoài là SUY LUẬN từ ảnh. Chỉ mặt đứng. CHƯA chạy trên SketchUp thật.

KhungGan v1.1.0 (2026-12-17): [Phúc] bản 1.0.0 làm không đúng ảnh (đếm và đo ẩu). Đo lại: thanh ngang đặt nằm ở 0/11/60/100% chiều cao từ đỉnh; thanh đứng ngoài thanh ngang, dừng ở thanh thứ hai, không đứng sát góc gấp. Bản lề tam giác ở góc lõm trong ảnh CHƯA làm. CHƯA chạy trên SketchUp thật.

KhungGan v1.2.0 (2026-12-17): LỖI [Phúc] báo: ô trống + "undefined", khung mất thanh ngang, do DEF khai báo `unless defined?` nên cập nhật nóng giữ bản cũ. Mặc định phải là HÀM, không phải hằng số. Khi làm theo ref: TỰ dựng thử ra ảnh và so với ref trước khi giao.

KhungGan v1.3.0 (2026-12-17): [Phúc] khoanh đáy ảnh: còn sót khe cách sàn (ước 4% chiều cao tường). Thông số đo từ ref phải hiện trong tool và sửa được. Nâng group chứa tường (nhớ attribute lifted). CHƯA chạy trên SketchUp thật.

KhungGan v1.3.1 (2026-12-17): LỖI [Phúc] báo: bản 1.3.0 tự nâng cả tường công trình. TUYỆT ĐỐI không di chuyển/sửa hình của Phúc khi chỉ được nhờ chỉnh khung; khe cách sàn chỉ áp cho thanh ngang dưới. Thanh giữa (chữ "giữa") cách đều thanh trên và dưới.

KhungGan v1.4.0 (2026-12-19): [Phúc] muốn khung cũ + khung mới (dày, ref) đều có trong tool khung. Mục "Khung chống chữ A" (ChongTool, chong_frame, kiểu 'cu'/'day', khoá c_*). LenhMoi/khung_day.rb đổi cả block sang kiểu dày, đồng đều (bản chép kế bên, tự xoá bản cũ, thuộc tính PhucKhungDay). Số đo kiểu dày là suy luận từ ảnh ref. CHƯA chạy trên SketchUp thật.

KhungGan v1.4.1 (2026-12-19): [Phúc] chê kiểu Dày khác ref. Đo lại: chân vươn ~35%, đỉnh 96%, 3 thanh chống ngắn giữa bề rộng chân (17/41/65%), 2 thanh chéo chữ K, thanh nối mảnh. Suy luận từ ảnh. CHƯA chạy trên SketchUp thật.

KhungGan v1.5.0 (2026-12-19): [Phúc] chốt 'hệ khung chuẩn' (file riêng, thư mục chat 'Vẽ khung gỗ bằng RB') thay các khung trong block đỏ. Kiểu 'chuan' trong chong_frame + LenhMoi/khung_chuan.rb; kích thước từ báo cáo -cho-claude.txt, tỉ lệ theo cao cột. CHƯA chạy trên SketchUp thật.
