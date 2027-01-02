# TuongGachCong – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

## Tool "Tường gạch cong" (tools/TuongGachCong, module PhucBoTool::TuongGachCong)

v1.0.0 (2026-12-05, bản demo): nhập số liệu tường thật, chia cho tỷ lệ (mặc định 1/3). Tỷ lệ nguyên: viên mini =

(viên thật - (n-1)·mạch cắt)/n (180×80×40, cắt 1 mm -> 59,3×26×12,7; 27 viên/viên thật); bề dày: số lớp = ceil, gọt

bề rộng cho khít (400 thật -> 5 lớp rộng 24). Viên chữ nhật đặt tiếp tuyến, góc tính ở mặt trong, so le, cắt ngắn ở

hai đầu cung. plan() là Ruby thuần; đã thử bằng Ruby + mock, CHƯA chạy trên SketchUp thật. Chờ phản hồi người dùng.

v1.1.0: người dùng yêu cầu gạch trước/sau so le -> mọi lớp chung góc chia theo lớp ngoài cùng, viên lớp trong gọt ngắn.

v1.2.0: ô bond ('3' mặc định,'5','1','0'=toàn ngang,'doc'). Hàng ngang: hn=ceil lớp theo bề dày (400 thật -> 3 đoạn 42,2), rộng theo cung = viên đủ rộng.

v1.3.0: build_selected: lấy cạnh đang chọn -> chains (ngắt ở ngã ba/góc >35°) -> path_plan (mm thật) dựng tại chỗ. Người dùng gửi ảnh: tường tròn lớn + 2 vách thẳng có cửa, muốn chọn khu vực rồi bấm tạo gạch. CHƯA xử lý: lanh tô trên cửa, khoá góc/giao tường.

HuongDan.txt (2026-12-05): hướng dẫn cài rút còn 5 bước, thêm mô tả Tường gạch cong.

TuongGachCong chưa khoá góc, chưa xếp trên cửa.

TuongGachCong v1.5.0 (2026-12-05): người dùng gửi ảnh lò gạch (giật cấp, vòm chân) + tường sau ghế (Flemish); chọn: tầng = mỗi dải một kiểu VÀ thụt cấp, preview hình trong tool, cả hai kiểu dựng. p['tiers']=[{h,bond,set}], p['arch']={on,w,h,sp}; slots() sinh khoảng 1 chiều rồi trừ ô vòm; preview()/path_preview() vẽ mặt ngoài khai triển trên canvas. Chưa chọn: màu gạch loang, gạch hở. Đã thử Ruby mock + Chromium, CHƯA chạy trên SketchUp thật.

TuongGachCong v1.6.0 (2026-12-05): ảnh sách Brick Studies; người dùng chọn thêm 3 kiểu hở, mục đích mô hình tường thu nhỏ, viên mini cắt từ 180×80×40. bond 'dan' (dày = dài viên), 'luoi' (dày = rộng viên), 'xoi' (viên ngang cách khe); p['gap'] mm thật; open? so le theo hàng để lỗ thông. Cấu tạo 'dan' là suy đoán từ ảnh. CHƯA chạy trên SketchUp thật.

TuongGachCong v1.7.0 (2026-12-05): ảnh người dùng khoanh đỏ = kiểu CHÍNH cần làm. bond 'ro': hàng chẵn viên dọc liền (mạch thẳng cột), hàng lẻ viên ngang tim đặt đúng mạch; dày = dài viên; p['wythes'] 2 (mặc định) hoặc 1. Số lớp dọc phía sau là SUY ĐOÁN, chờ người dùng xác nhận. CHƯA chạy trên SketchUp thật.

TuongGachCong v1.8.0 (2026-12-05): người dùng yêu cầu luôn ghi kích thước vữa và độ dài gạch. dims() -> bảng + hình chi tiết + bảng cắt trong dialog. Đổi pitch_h = cao mini + mạch (trước đó mạch ngang bị dày hơn số nhập do cộng cả hao mạch cắt). CHƯA chạy trên SketchUp thật.
