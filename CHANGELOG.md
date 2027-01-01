# Nhật ký cập nhật – BoToolSketchUp

Dòng dạng `- Bộ Tool SketchUp v<phiên bản>: ...` (bảng) hoặc `- <TênThưMụcTool> v<phiên bản>: ...` (tool); bảng hiện dòng này trong khung "Có bản mới".

## 2027-01-02
- Bộ Tool SketchUp v1.61.0: trả về bố cục cũ, chỉ giữ tên SketchUp và phông chữ mới.
- Bộ Tool SketchUp v1.60.0: giao diện mới giống trang tải trên web: nền trắng, chữ Playfair, nhóm đánh số.

## 2027-01-01
- Gói MCP đổi tên file cài thành MCP/botool-mcp.mcpb (nội dung giữ nguyên).
- Bộ Tool SketchUp v1.59.0: cầu nối Claude hiểu lệnh tắt (mỗi việc một dòng), ít token hơn nhiều. Gói MCP 3.0 thêm AutoCAD và Photoshop.
- CauNoiMCP v1.2.0: lệnh tắt tuong, cot, san, dam, lo, doi, chep, xoay, co, xoa.
- Bộ Tool SketchUp v1.58.0: cầu nối Claude thêm lệnh tóm tắt mô hình, vật đang chọn; tool mới "Lệnh đã lưu" (bấm chạy, không tốn token). Gói MCP 2.0 dùng chung cho SketchUp và Revit.
- CauNoiMCP v1.1.0: có sẵn lệnh tom_tat, dang_chon.
- LenhDaLuu v1.0.0: lệnh Claude đã lưu thành nút bấm.

## 2026-12-31
- Web chụp công trình: địa chỉ có dịch vụ dự phòng (Photon, BigDataCloud) khi OpenStreetMap lỗi, giới hạn chờ 8 giây, hiện rõ mã lỗi thay cho "cần mạng".

## 2026-12-30
- Bộ Tool SketchUp v1.57.0: "Diễn họa nét nhạt" đổi được màu và độ dày nét cả mô hình.
- NetNhat v1.2.0: [Nho] mục "Nét toàn mô hình": chọn màu nét bất kỳ, độ dày 1–8 (dùng Depth cue), viền ngoài; chỉnh nét không đổi mặt; chọn độ dày nét cho ảnh xuất. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.56.0: thay cây bằng ảnh cây bạn tải về (chọn thư mục).
- CayNguoi v1.2.0: [Nho] cây lấy từ Pinterest, không tự vẽ: chọn thư mục ảnh PNG/JPG, tool bỏ nền trắng, đổi xám nhạt; bỏ cây tự vẽ. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.55.0: "Cây, người trắng đen" có sẵn cây nét mảnh; người xám nhiều sắc.
- CayNguoi v1.1.0: [Nho] cây mặc định là cây nét mảnh, tán thoáng (không cần chọn file); chọn file cây thì bỏ màu rêu; người lấy từ file gốc, tự đổi xám nhiều sắc, không tô đen. Thử Ruby mock, bản trong tool CHƯA chạy trên SketchUp thật.
- Thư viện ảnh cây nét mảnh, tán thoáng, bụi và cỏ ở ThuVien/cay-net/.
- Bộ Tool SketchUp v1.54.0: "Thép I" đổi được thanh I thành thép hộp.
- ThepI v1.1.0: [Nho] biến các thanh thép I thành thép hộp: tự tìm mọi thanh tool đã dựng, giữ cao, rộng, vết cắt chéo; chọn dày thành, tất cả hoặc chỉ thanh cánh; thanh cũ chỉ ẩn. Thử Ruby thuần, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.53.1: nút về như trước khi diễn họa nằm đầu bảng.
- NetNhat v1.1.3: [Nho] một nút ở đầu bảng trả lại góc nhìn, style, bóng đổ, cây và người như trước khi diễn họa.
- Bộ Tool SketchUp v1.53.0: thêm tool "Cây, người trắng đen (thay ngẫu nhiên)"; sửa đổi góc trục đo làm công trình quay hướng khác.
- CayNguoi v1.0.0: [Nho] thay cây và người đang có bằng bản lấy ngẫu nhiên từ file .skp đã chuyển trắng đen; tick chọn loại cần thay, bản cũ chỉ ẩn, có nút trả lại. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- NetNhat v1.1.2: [Nho] bấm góc khác giữ nguyên hướng đang nhìn (mẫu isometric chỉ đổi độ cao), xoay 90° tính từ hướng đang nhìn.
- Bộ Tool SketchUp v1.52.1: cập nhật "Diễn họa nét nhạt".
- NetNhat v1.1.1: sửa "Trả lại như cũ" trên SU 2021; đổi góc giữ nguyên chỗ đang xem; thêm giờ nắng và Xuất ảnh PNG; 3 style ref lấy số đã thử trên SU 2021.
- Bộ Tool SketchUp v1.52.0: "Diễn họa nét nhạt" thêm góc trục đo và style chỉnh được.
- NetNhat v1.1.0: [Nho] thêm 6 góc nhìn không tụ (isometric, kiểu ảnh ref), chỉnh xoay và độ cao; 4 style (3 style theo ảnh ref), chỉnh màu mặt, nền, nét, viền, sáng tối; lưu style riêng. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.51.0: thêm tool "Hiện hết vật bị ẩn" (nhóm Tiện ích).
- HienTatCa v1.0.0: [Nho] ẩn xong bỏ ẩn khó lấy lại: một nút hiện mọi vật bị ẩn kể cả trong group/component và bật lại tag đang tắt, Ctrl+Z trả lại; nét ẩn trên mặt đang hiện thì hỏi trước. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- KichThuocMai v1.0.2: bỏ qua bản copy làm tay; hộp chung đường tường nhưng cách nhau không bị gộp; chỉ nhận hộp cỡ mô hình (rộng 80–120, dài 100–200, sâu 30–80 mm); đế ghi rộng phủ bì.
- Bộ Tool SketchUp v1.50.0: sửa nút Ghi kích thước mái theo chẩn đoán trên model thật.
- KichThuocMai v1.0.1: mái vẽ phẳng trong một nhóm thì tách từng mái theo cạnh dính nhau; đỉnh chóp cao hơn tường một chút vẫn nhận; bỏ qua các bản copy làm tay; tách số đè nhau kỹ hơn.
- Bộ Tool SketchUp v1.49.0: sửa nút Ghi kích thước mái.
- KichThuocMai v1.0.0: nút mới "Ghi kích thước mái" (nhóm Làm mô hình): tự tìm khối mái chưa ghi số, copy ra kế bên, tô mỗi mái một màu trong suốt, kích thước cùng màu.
- CauNoiMCP v1.0.1: sửa lỗi chạy lệnh mà không trả lời khi code đặt trùng tên biến bên trong cầu nối.
- Bộ Tool SketchUp v1.48.0: thêm nút Ghi kích thước mái.
- Bộ Tool SketchUp v1.47.0: cập nhật "Đánh dấu mái lên tường".
- DauMaiTuong v1.1.0: [Nho] muốn chiếu qua mặt một bên tường: bấm vào mặt tường nào thì cạnh mái được chiếu ngang sang đúng mặt đó, kể cả chưa chạm, ghi cao độ và khoảng cách mái tới tường; Enter để tự tìm chỗ chạm như trước. Thử Ruby và SketchUp giả lập, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.46.0: thêm tool "Đánh dấu mái lên tường" (nhóm Mô hình).
- DauMaiTuong v1.0.0: [Nho] muốn cạnh mái chạm tường thì có dấu trên tường: tự tìm mọi chỗ mái dốc chạm/hở ít/xuyên tường đứng, vạch nét đỏ và ghi cao độ hai đầu trong nhóm riêng, không sửa tường và mái. Thử Ruby thường và SketchUp giả lập, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.45.0: cập nhật "Dàn mặt ra giấy cắt" (tăng số vì 1.44.0 đã dùng cho Cầu nối Claude).
- CauNoiMCP v1.0.0: [Nho] MCP gọn cho Claude Desktop: 2 công cụ (chạy Ruby, gọi lệnh đã lưu), bật/tắt trong bảng; kèm file MCP/botool-sketchup.mcpb. Thử SketchUp giả lập, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.44.0: thêm tool "Cầu nối Claude (MCP)" (nhóm Kết nối).
- DanGiay v1.2.0: [Phúc] muốn dời nguyên miếng gỗ nằm lên mặt phẳng, giữ tên: kiểu "Kích thước thật" nay dời cả miếng (bề dày, vật liệu); chọn chữ cái đặt tên trong bảng, số tự nhảy (A01, A02…, mỗi chữ đếm riêng); tick "Giữ lại miếng gốc" nếu chỉ muốn chép. Ctrl+Z trả lại.
- DanGiay v1.1.0: [Phúc] chỉ cần dùng kích thước thật và dàn lên mặt phẳng mới vẽ: thêm kiểu "Kích thước thật" (mặc định), bấm lên mặt nào đặt lên mặt đó, không giới hạn khổ giấy; kiểu tờ giấy + PDF vẫn chọn được.
- Bộ Tool SketchUp v1.43.0: cập nhật "Dàn mặt ra giấy cắt".
- DanGiay v1.0.0: [Phúc] cần dàn các mặt đứng/xiên ra giấy để in và cắt: bấm 3 điểm trên mặt, bấm chỗ đặt, mảnh được trải phẳng lên tờ giấy chung đúng tỷ lệ; xuất PDF đúng cỡ. Thử Ruby mock và xem PDF, CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.42.0: thêm tool "Dàn mặt ra giấy cắt" (nhóm In ấn).

## 2026-12-26
- Quy trình (26.12.2026): [Phúc] chỉ dùng Sonnet, trừ khi Phúc tự chọn model khác.

## 2026-12-25
- Web/chup-cong-trinh (25.12.2026): [Phúc] ảnh chụp thử cũ còn nằm trong trang, thêm nút nhỏ "Làm mới" bên trái nút Lưu, hỏi lại rồi xoá ảnh đang giữ trong trang; thêm "Xem ảnh" để xem lại, xoá từng tấm rồi mới lưu. Thử Chromium giả lập, CHƯA thử iPhone thật.
- Quy trình: tool mới/tính năng lớn viết đặc tả trước (spec-kit bản gọn), xem CLAUDE.md.

## 2026-12-23
- Web/chup-cong-trinh (23.12.2026): [Nho] chụp là tự giữ ảnh, chụp tiếp không hỏi (bỏ màn hình xem lại và câu hỏi thiếu GPS); lưu cả đợt vào Ảnh bằng một nút. Thử Chromium giả lập, CHƯA thử iPhone thật.
- Web/chup-cong-trinh: trang chụp ảnh đóng dấu cho iPhone (chạy qua GitHub Pages, không thuộc bảng Bộ Tool). CHƯA thử trên iPhone thật.

## 2026-12-21
- dien_tich_tuong.rb v4.2 + dat_ten_tuong.rb: [Phúc] 'TỰ KIỂM LẠI ĐI' (ảnh): B2 thật 10,02 m2 mà tool ra 18,23 (không đều, 400 mm). SUY LUẬN: 18,23 - 10,02 = 8,21 = đúng diện tích một tấm khác (?22/G1) => tấm đó là group chứa thêm tấm rời bên trong, tool cộng cả hai. Nay tách mặt thành KHỐI RỜI (liên thông qua cạnh chung trong cùng group), chỉ đo khối lớn nhất, cột mới 'Khối rời BỎ QUA' + cờ 'GỒM n KHỐI RỜI'. Chữ tên bị lật gương (det<0): trước đây chữ diện tích đọc đúng từ phía NGƯỢC với chữ tên (nhìn từ mặt sau thấy lật); nay giữ xa/ya và z'=xa x ya để cùng phía. Chữ 'X m2' to không kèm độ dày trên ảnh (A1, B2, B3, F1...) KHÔNG phải của v4: là chữ cũ (v1/v2 hoặc tự gõ), tool không xoá. Thử Ruby mock (2 khối rời ra 10,0 thay vì 26), CHƯA chạy trên SketchUp thật.
- dien_tich_tuong.rb v4.1 + dat_ten_tuong.rb: [Phúc] tool đặt tên phóng tới kính bình thường (hỏi 0.00 m2). Bỏ mọi tấm không đo được diện tích hoặc < 0,3 m2 (nguyên nhân 0.00: tấm không có mặt để đo, SUY LUẬN); khi hỏi tên thì CHỌN (tô sáng) đúng tấm, trống = bỏ qua, Hủy = dừng vẫn giữ tên đã đặt. CHƯA chạy trên SketchUp thật.
- LenhMoi/dien_tich_tuong.rb v4 + dat_ten_tuong.rb: [Phúc] chạy v3 nhận 39 tấm nhưng tên ra ?k. Thêm: tự nhận dạng chữ tên 3D (so tỉ lệ/số lỗ/độ đặc với chữ Montserrat, Arial do SketchUp tạo; không chắc thì ?k), ghép cặp tấm tách/tại chỗ theo diện tích + độ dày, tên đặt tay lưu ở thuộc tính MÔ HÌNH (không ghi vào tường), cột 'Kiểm riêng' cho tấm dày lạ. CHƯA chạy trên SketchUp thật; phần nhận dạng chữ chưa hiệu chỉnh với font thật.
- LenhMoi/dien_tich_tuong.rb v3 + xoa_chu_thich_tuong.rb: [Phúc] v2 quét cả nhà máy/cây, rải chữ 2D và số đo khắp nơi. Nay CHỈ nhận tấm tường TRONG SUỐT dạng tấm có chữ tên 3D (suy luận từ ảnh); diện tích ghi bằng CHỮ 3D Montserrat đậm (cao 30% chữ tên) ngay dưới chữ tên, cùng hướng đọc; bỏ Dimension; quá 80 tấm thì dừng; hỏi OK trước khi ghi. File xoá chú thích riêng gỡ mọi nhóm v1–v3. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
- LenhMoi dien_tich_tuong.rb v2 (2026-12-21): LỖI [Phúc] chạy xong chỉ ra D, L, M (0,00 / 36,81 'không đều'), không thấy A1, A2, i2, H2... Nguyên nhân (suy luận): v1 tìm theo TÊN group, nhưng chữ tên là chữ 3D không có tên đọc được; D, L, M là chính các group chữ/vật nhỏ khác trùng dạng tên; 0,00 = diện tích chữ nhỏ làm tròn; 36,81 là một tấm lớn khác; 'không đều' do so cả các mặt nhỏ. Sửa: tường = group/component dạng TẤM (dày <= 0,6 m, rộng >= 0,5 m) có chữ/group con bên trong, đọc tên từ group/Text con nếu có, không thì '?k' + bảng đối chiếu (tên group, definition, group con, toạ độ tâm); bỏ chữ 3D nhỏ (<= 1 m) khỏi diện tích; 'không đều' chỉ xét các mặt >= 50% mặt lớn; in danh sách nhóm cấp ngoài đã bỏ qua + lý do; thêm require tmpdir (mock bắt được lỗi). Đã thử Ruby mock (tường 3x2x0,2 -> 6,00 m2/200 mm; xoay 30 độ 4x2,5x0,3 -> 10,00/300; con tên i2 -> I2 4,00/100; tường không đổi trước/sau). CHƯA chạy trên SketchUp thật.
- LenhMoi dien_tich_tuong.rb (cập nhật 2026-12-21): [Phúc] 'nhớ kèm độ dày từng tường' + 'chú thích DIM vô'. HIỂU (suy luận): độ dày = khoảng cách hai mặt chính, ghi cạnh diện tích ("A1: 9,92 m² · dày 200 mm"), vẽ thêm Dimension (ô như "200 mm" trong ảnh H2) trong group 'Chú thích diện tích tường' (không đụng tường), cột 'Dày (mm)' trong bảng xuất; hai mặt lệch >2 mm thì ghi 'không đều'. Diện tích vẫn bằng chữ. CHƯA chạy trên SketchUp thật (add_dimension_linear chưa thử).
- LenhMoi dien_tich_tuong.rb (2026-12-21): [Phúc gạch X miếng mỏng ở mép trên: "miếng này bị dư"; HIỂU (suy luận): là mặt cạnh dày vuông góc mặt tường, tool bỏ qua và báo diện tích bỏ qua, không xoá] [Phúc] đã đánh số từng tường (A1, A2, D, F2...), muốn đo diện tích khối tường và ghi lên mặt tường, tường 2 mặt chênh nhau thì lấy mặt lớn; ghi ở cả bản tách ra và bản đúng vị trí; điền Google Sheet. QUY TẮC CỨNG của Phúc: TƯỜNG CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG (sửa là đổi cả mô hình) -> tool CHỈ ĐỌC tường, chữ "A1: 9,92 m²" nằm trong một group riêng 'Chú thích diện tích tường' (tag riêng), xoá = xoá group, một bước Ctrl+Z; trước/sau so số mặt, cạnh, diện tích, vị trí, hộp bao của từng tường. Tìm tường theo tên group/component, hoặc chữ/group con tên A1.. bên trong; không thấy thì nhận tấm mỏng và in toạ độ để đối chiếu. Diện tích = tổng mặt cùng hướng, lấy phía lớn hơn; cùng tên (bản tách + bản đúng chỗ) lấy bản lớn nhất. Xuất TSV vào Documents/DienTichTuong_<giờ>.txt + clipboard (Windows). Kiểm Ruby 2.7 (Parser), CHƯA chạy trên SketchUp thật; chưa biết chữ tên là group tên hay chữ 3D không tên (nếu không tên thì ra '?n', cần Phúc xác nhận).
- Bộ Tool SketchUp v1.41.1: Gõ chữ không còn bị lật gương.
- GoChu v1.3.1: [Phúc] 'nó còn bị ngược nữa' (ảnh chữ C lật gương; hộp thoại trong ảnh chưa có ô Đặt lên mặt nên là bản cũ chưa cập nhật). Nguyên nhân (suy luận): "Dựng đứng" cũ chỉ xoay 90° quanh X nên mặt chữ luôn hướng -Y, nhìn từ phía +Y thì thấy ngược. Sửa: "Dựng đứng" không có mặt thì quay mặt chữ về phía người xem; khung chữ luôn (x, y, pháp tuyến) thuận tay phải với pháp tuyến hướng người xem. Đã kiểm bằng phép tính vector ở 5 hướng mặt (đứng, xiên, quay ngược): x × y = pháp tuyến, y hướng lên. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.41.0: Gõ chữ đặt lên mặt xiên.
- GoChu v1.3.0: [Phúc] 'font chữ đặt lên mặt phẳng xiên'. Thêm ô "Đặt lên mặt (kể cả mặt xiên)" (mặc định bật): rê chuột lên mặt bất kỳ (kể cả mặt trong group/component, mặt nghiêng), mặt được viền xanh, chữ nằm sát mặt đó: trục ngang = nằm ngang trên mặt (chữ đọc trái sang phải), trục dọc = dốc theo mặt, chiều dày đùn ra phía người xem; mặt nằm ngang thì theo phương ngang màn hình. Kéo scale đo theo phương trong mặt. Chữ phẳng (dày 0) nhích 0,1 mm khỏi mặt. Không trỏ vào mặt nào thì đặt tự do như cũ. Giới hạn (SUY LUẬN): chữ dựng theo toạ độ thế giới, nên khi đang mở sửa trong group đã dời/xoay thì vị trí có thể lệch. Kiểm cú pháp Ruby 2.7; CHƯA chạy trên SketchUp thật (InputPoint#face/#transformation cho mặt trong group chưa kiểm).
- Bộ Tool SketchUp v1.40.0: tool đã ghim hiện thành nút icon trên THANH CÔNG CỤ thật của SketchUp (thanh "Tool đã ghim (Bộ Tool)", cùng hàng với thanh gốc). [Phúc] gửi ảnh khoanh đỏ hàng thanh công cụ: muốn các tool ghim nằm ra ngoài đó. Thanh dựng lúc mở SketchUp từ danh sách ghim; ghim thêm lúc đang chạy thì nút hiện ngay (thử), bỏ ghim thì nút xám và biến mất khi mở lại SketchUp (SUY LUẬN: UI::Toolbar không bớt nút lúc chạy). Icon = icon.svg của tool. Thanh nhỏ cũ (Thanh Tool) vẫn giữ. Kéo thanh tới hàng mong muốn một lần, SketchUp nhớ vị trí. Kiểm cú pháp Ruby 2.7; CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.39.0: thêm tool Nhìn thẳng góc mặt.
- NhinThang v1.0.0: [Phúc] 'chọn mặt phẳng thì màn hình nhìn thẳng góc với mặt đó'. Bấm vào mặt (kể cả mặt trong group/component), camera quay tới điểm bấm, nhìn vuông góc mặt, từ phía người xem; giữ khoảng cách và kiểu chiếu (song song/phối cảnh) đang dùng; hướng lên = trục Z chiếu vào mặt (mặt nằm ngang thì theo hướng lên của camera hiện tại). Bấm tiếp mặt khác, Esc thoát; không đổi mô hình, không cần chọn trước. Phần tính camera đã thử bằng Ruby mock; CHƯA chạy trên SketchUp thật (PickHelper#transformation_at cho mặt trong group chưa kiểm). Không tự phóng vừa mặt (SUY LUẬN: chỉ cần hướng nhìn).

## 2026-12-19
- Bộ Tool SketchUp v1.38.5: Giao cắt nâng cao sửa thẻ Khoét lỗ không bấm được.
- GiaoCatNangCao v1.3.3: [Phúc] 'tôi chọn cái đó ko đc'. NGUYÊN NHÂN (suy luận chắc từ mã): MODES/TITLES khai báo `unless defined?` nên cập nhật nóng giữ danh sách cũ không có 'hole', callback từ chối kiểu mới (cùng lỗi KhungGan v1.2.0). Đổi thành hàm modes/titles. Luôn mở với kiểu Khoét lỗ được chọn sẵn, thẻ to có viền xanh + nhãn KHUYÊN DÙNG, nút Xem trước/Áp dụng cố định ở đáy hộp thoại, 3 bước ghi ở đầu. Đã thử Playwright (bấm thẻ ra lệnh mode hole, mô tả đổi). CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.38.4: Giao cắt nâng cao báo kết quả rõ hơn.
- GiaoCatNangCao v1.3.1: [Phúc] bấm Áp dụng 'không thấy thêm gì hết'. Nguyên nhân (suy luận từ ảnh): đang ở kiểu Đường giao + 'tại chỗ, ẩn A và B gốc' nên vật gốc bị ẩn, chỉ còn nhóm đường. Sửa: Đường giao luôn nằm đúng chỗ, KHÔNG ẩn A/B, vẽ nét đỏ đậm trong khung nhìn và báo số đoạn/độ dài. Khoét lỗ báo rõ khi không có phần chồng (chỉ chạm) hoặc chỉ lướt mép. Ô Kết quả bị khoá với hai kiểu này. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.38.3: Giao cắt nâng cao thêm kiểu Khoét lỗ + đường giao (A, B giữ nguyên).
- GiaoCatNangCao v1.3.0: [Phúc] (ảnh nút Intersect của Solid Tools) 'chỉ cần tạo cái lỗ, cái vần giao, còn lại hai vật giữ nguyên'. Thêm kiểu "Khoét lỗ + đường giao" làm mặc định (khoá lưu mới mode13): sửa thẳng A tại chỗ (bỏ mặt A nằm trong B nở khe hở, giữ viền giao), B không đụng, không chép kế bên, đệ quy vào group/component lồng, một bước Ctrl+Z. A phải là group/component (suy luận, chưa hỗ trợ mặt rời). CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.38.2: Giao cắt nâng cao chừa khe hở 5 mm.
- GiaoCatNangCao v1.2.0: [Phúc] 'cắt đi thì muốn phần cắt rộng hơn khoảng 5 ly'. Ô "Chừa khe hở quanh B" mặc định 5 mm cho Đâm thủng và A cắt bởi B (khoá lưu mới 'khe' nên không dính giá trị 0 cũ). Đổi cách nở: dời từng đỉnh của B ra ngoài theo pháp tuyến các mặt kề (nối góc miter, mọi mặt dời đúng d, đúng cả với thanh xiên), thay cho nở theo 3 trục. Chiều ngoài xác định bằng tia chẵn lẻ; B hở không xác định được thì giữ chiều pháp tuyến sẵn có (suy luận). CHƯA chạy trên SketchUp thật (transform_by_vectors cho đỉnh).
- Bộ Tool SketchUp v1.38.1: Giao cắt nâng cao thêm kiểu Đâm thủng.
- GiaoCatNangCao v1.1.0: [Phúc] gửi ảnh: muốn nguyên group (nhiều thanh) đâm thủng 2 tấm tường. Thêm kiểu "Đâm thủng: B đâm thủng các A" (mặc định), nhiều tường A cùng lúc, ô "Chừa khe hở quanh B" (mm, xấp xỉ: nở B theo 3 trục), "Giữ thành lỗ" cho cả Đâm thủng và A cắt bởi B. Sửa nhận lỗ: mảnh của A có mọi cạnh là cạnh giao (vòng giao khép kín) cũng tính là lỗ dù B không kín (trước chỉ dựa vào tia chẵn lẻ nên B là group hở thì không khoét). Luôn giao cắt cả hai chiều để nhận cạnh giao. Chưa chạy trên SketchUp thật; nghi (suy luận) ảnh Phúc gửi đang chọn group làm A (bị cắt) nên không ra lỗ.
- Bộ Tool SketchUp v1.38.0: thêm tool Giao cắt nâng cao.
- GiaoCatNangCao v1.0.0: [Phúc] muốn cắt/giao phần giao giữa các vật, group, hoặc 2 đối tượng bất kỳ mà không cần là solid (Solid Tools đòi kín) và phải nhìn rõ cái nào cắt cái nào. Chọn ngay trong tool (không dùng vùng chọn sẵn): A = vật bị cắt (xanh dương), B = vật dùng để cắt (cam), nhiều vật bằng Shift, nút đổi A↔B, 4 kiểu: Đường giao, A cắt bởi B (tuỳ chọn giữ thành lỗ), Giữ phần giao, Chia A theo B; xem trước đường giao nét đỏ; làm trên bản chép phẳng, kết quả kế bên hoặc tại chỗ (ẩn gốc), một bước Ctrl+Z. Giao bằng Entities#intersect_with; trong/ngoài xét bằng tia chẵn lẻ từng vỏ (không cần solid, vỏ hở chỉ là ước đoán). CHƯA chạy trên SketchUp thật (đã thử phần tính + mock xem trước).

- LenhMoi/phuong_an_moi_khung_chuan_bao_cat.rb + bao_cat_len_khung.rb (bản 2): [Phúc] 'chọn vật thể sai, xếp trong Component_49.skp'. Nay ưu tiên Component#49 (tự tìm trong model, không có thì nạp Component_49.skp từ Tải về/Desktop/Documents, chép kế bên); chân xiên nhận theo hình học (không dựa tên nhóm), bao cát nhận theo vật liệu sandbag/_21, mẫu bao = bao lá trong file. Không đưa file .skp vào kho công khai. CHƯA chạy trên SketchUp thật.
- LenhMoi phuong_an_moi_khung_chuan_bao_cat.rb: [Phúc] báo bao_cat_len_khung.rb đòi chạy khung chuẩn trước; quy tắc CỰC QUAN TRỌNG: script chạy ĐỘC LẬP (không chọn, không chạy script khác trước), rườm rà thì xuất sẵn file .rb hoàn chỉnh. File này gộp khung_chuan + bao cát: tự tìm phương án gốc, dựng bản mới kế bên có khung chuẩn, đặt bao cát lên chân xiên, một lần chạy, một bước Ctrl+Z; tự xoá bản do khung_chuan.rb/bao_cat_len_khung.rb/chính nó tạo. Rà các script: chong_chu_a.rb bỏ dùng vùng chọn; bo_chong_thay_bao.rb và bao_cat_len_khung.rb rời danh sách (chu_a_day_du.rb và file mới đã thay). CHƯA chạy trên SketchUp thật (đã kiểm Ruby 2.7 bằng gem parser).
- LenhMoi bao_cat_len_khung.rb: [Phúc] 'đặt các bao cát này lên các khung tôi khoanh đỏ như kiểu trong ref' (ảnh ref: bao nằm trên thanh sàn sát chân xiên, bao trên tựa vào chân). Tự tìm mọi phương án có nhóm 'He chong chuan', chép bản mới kế bên (không đè), ẩn bao cát cũ trong bản mới (không xoá), đặt bao theo từng chân xiên; không cần chọn; chạy lại thay bản cũ; một bước Ctrl+Z. SUY LUẬN: số bao mỗi chân 3,2,1 lặp (đếm từ ảnh ref), cỡ bao giữ theo bao cũ, bao nằm trên thanh sàn (z sàn + 0,24 hệ số), không biết phương án nào Nho khoanh nên làm cho mọi phương án có khung chuẩn. CHƯA chạy trên SketchUp thật (đã kiểm Ruby 2.7 bằng gem parser, tự kiểm số bao).
- LenhMoi khung_chuan.rb bản 3 (+ khung_day.rb, chu_a_day_du.rb, dung_8_de_vang.rb): [Phúc] 'cứ tạo mới kế bên, đừng bao giờ chọn đối tượng trong SU nữa' (script báo 'Trong vùng chọn không có hệ chống chữ A'). Script KHÔNG dùng vùng chọn: tự tìm nhóm cấp ngoài có hệ chống chữ A + nhóm kề (đế, block) trùng mặt bằng (bỏ nhóm quá lớn là bối cảnh), mỗi phương án tìm được tạo một bản mới kế bên (không đè), khung chuẩn dựng sẵn; chạy lại thay bản cũ. SUY LUẬN: nhận diện bằng hệ chống/vị trí chứ không bằng tên (tên group trong .dae bị mất); nhiều phương án thì làm hết. CHƯA chạy trên SketchUp thật.
- LenhMoi khung_chuan.rb bản 2: [Phúc] 'tạo nguyên cái phương án mới kế bên'. HIỂU (suy luận): chép NGUYÊN phương án (đế + block + mọi thứ đang chọn) thành một phương án mới đặt kế bên theo hàng, dịch ngang đến khi không đè vật khác; khung chuẩn dựng trong bản chép đó, phương án gốc không đổi, tự xoá bản chép cũ, một bước Ctrl+Z. Cách dùng: chọn nguyên phương án (đế + block) rồi chạy. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.5: Khung gân thêm kiểu khung Chuẩn.
- KhungGan v1.5.0 + LenhMoi/khung_chuan.rb: [Phúc] muốn dùng chính 'hệ khung chuẩn' mình đã tạo (hệ khung chuẩn.skp + báo cáo -cho-claude.txt) thay cho các khung trong block đỏ. Số đo lấy từ báo cáo (cao 4,19 m): chân xiên 0,05x0,10 đỉnh 3,66 chạm đất x 2,14; 3 thanh ngang kẹp đôi 0,02x0,10 ở z 0,14/1,57/3,00 dài 2,38/1,40/0,57; chống chéo 0,88x1,77 từ sàn; thanh dọc 0,05x0,15 và xà sàn 0,15x0,05; mọi kích thước tỉ lệ theo cao cột công trình. Script: bản chép kế bên, đều khoảng cách, tự xoá bản chép cũ (PhucKhungChuan), một bước Ctrl+Z, giữ bao cát; dùng cột có sẵn của công trình. Tool Khung gân có thêm kiểu thứ 3 'Chuẩn'. SUY LUẬN: cao độ 2 thanh dọc (báo cáo chỉ ghi z 1,62 cho nhóm 3 thanh). CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.5: Khung chống chữ A: mỗi khung là một Component.
- KhungGan v1.5.0: [Phúc] muốn mỗi khung tool tạo ra là nguyên một Component để chỉnh hàng loạt (trước đây là group "Chong n", sửa phải làm từng cái). Nay dựng khung MỘT LẦN trong định nghĩa Component "Khung chong <kiểu>_<thông số>_<cao mm>_<rộng mm>" ở gốc, hướng +X, rồi đặt từng bản bằng xoay + dời tới chỗ bấm; các khung cùng kiểu, cùng cao, cùng rộng dùng CHUNG một định nghĩa (mở sửa một cái là cả loạt đổi theo), khác cao hoặc rộng thì sinh định nghĩa mới. Tên bản đặt vẫn "Chong n". Tự kiểm Ruby thường (giả lập Geom): khung trong Component trùng khít khung dựng trực tiếp ở 2 kiểu x 4 hướng, và 2 khung cùng cỡ dùng chung 1 định nghĩa; cú pháp Ruby 2.7 (gem parser) OK. LenhMoi/khung_day.rb chưa đổi. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.4: Khung gân: kiểu Dày sửa theo ref.
- KhungGan v1.4.1 + LenhMoi/khung_day.rb: [Phúc] 'bạn làm khác cái ref dữ vậy'. So lại ref với kết quả: chân xiên dốc hơn (vươn ~35% chiều cao, trước 50%); đỉnh chân xiên 96% (trước 92); 3 thanh chống NGẮN đặt GIỮA bề rộng chân ở 17/41/65% chiều cao (trước: 2 tầng thanh dài kẹp hai bên ló ra); thêm 2 thanh chéo phụ hình chữ K; thanh nối dọc mảnh hơn, sát thanh đứng, 2 tầng + thanh sàn; tiết diện chân 0,9w x 1,2w, thanh phụ 0,7w (trước: chân 1w x 1,4w, giằng 0,8w). Số đo lấy từ ảnh, tỷ lệ theo chiều cao tấm = SUY LUẬN. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.3: Khung gân thêm khung chống chữ A hai kiểu.
- KhungGan v1.4.0: [Phúc] muốn khung chống cũ và khung chống kiểu dày (ref) đều có trong tool khung để dùng lại. Thêm mục "Khung chống chữ A": chọn kiểu Dày (ref) hoặc Cũ, thông số % chiều cao (đỉnh chân xiên 92, vươn ra 50, giằng thấp 22, giằng cao 58, độ dày 1), bấm vào mặt tường là đặt một khung ở chỗ bấm, Esc thoát, mỗi khung là một group "Chong n" (Ctrl+Z được). Kiểu Cũ: hai chân xiên mảnh kẹp, 2 tầng giằng; kiểu Dày: một chân xiên to, 3 tầng giằng, thanh sàn (số đo là SUY LUẬN từ ảnh ref). Chưa có thanh nối giữa các khung và bao cát (dùng LenhMoi/khung_day.rb cho cả block). CHƯA chạy trên SketchUp thật; mới kiểm cú pháp.
- LenhMoi khung_day.rb: [Phúc] muốn đổi khung trong block khoanh đỏ sang kiểu khung dày như ảnh ref (ván phẳng, thanh đứng, chân xiên to, giằng ngang nhiều tầng, thanh sàn, bao cát) và cho các khung đồng đều. Chọn cả block rồi chạy: dựng BẢN CHÉP kế bên, ẩn thanh chống cũ trong bản chép (bao cát giữ chỗ cũ, khung đã bấm bỏ chống thì không dựng lại), dựng khung dày giống hệt nhau (cùng tiết diện, giằng 3 tầng, tuỳ chọn chọn lại các khung cách đều theo khoảng cách trung vị). Số đo kiểu dày là SUY LUẬN từ ảnh ref. Block gốc không đổi; mỗi lần chạy tự xoá bản chép do chính nó tạo (attribute PhucKhungDay), một bước Ctrl+Z. Tự kiểm Ruby thường (chon_deu), cú pháp Ruby 2.7; CHƯA chạy trên SketchUp thật.
- LenhMoi/dung_8_de_vang.rb bản 6: bỏ nấc ở chỗ nối đoạn thẳng với cung. Nguyên nhân: ở PA1, PA2, PA8 số hoá để lại bước ngang 0,06-0,36 m (rẽ ~90° rồi ~-90°) giữa đoạn thẳng và cung nên viền bị cụt. bo_nac() bỏ điểm gây bước, đoạn thẳng nối thẳng sang cung (lệch < 1°); tu_kiem kiểm còn nấc = 0. CHƯA chạy trên SketchUp thật.
- LenhMoi/dung_8_de_vang.rb bản 5: sửa mất nét ở đoạn cong. Nguyên nhân (suy luận, khớp ảnh): bản 4 đặt soft+smooth cho cả cạnh viền cong nên SketchUp ẩn nét. Nay chỉ cạnh đứng được làm mượt, cạnh viền trên/dưới luôn hiện. Hình học và cơ chế xoá bản cũ giữ nguyên. CHƯA chạy trên SketchUp thật.
- LenhMoi dung_8_de_vang.rb bản 4: [Phúc] 'đường thẳng phải ra thẳng, cong phải ra cong, sau đoạn cong có đường thẳng vuông góc' + 'tạo cái mới thì xoá pan cũ'. Viền dựng lại bằng hình học thật: chuỗi đoạn thẳng + cung tròn (tìm bằng quy hoạch động từ nét vàng), cạnh gần ngang/dọc ép đúng ngang/dọc, hai cạnh gần vuông góc ép đúng 90°, cung nối tiếp tuyến với hai đường thẳng. Mỗi lần chạy tự xoá nhóm do chính script tạo lần trước (PA_DeVang_n, CT_PA_DeVang_n) rồi dựng mới trong một bước Ctrl+Z; không đụng khối gốc, đế trắng cũ, nhóm khác. Vẽ đè lên ảnh: lệch tối đa vài px (≈0,3 m) trừ một chỗ ~1,4 m. Tự kiểm Ruby thường; CHƯA chạy trên SketchUp thật.
- LenhMoi dung_8_de_vang.rb bản 3: [Phúc] 'những chỗ cong phải rõ cong' (ảnh khuỷu/hõm cong trong viền vàng bị thành đoạn thẳng và góc nhọn). Lỗi bản 2: đoạn cong ngắn giữa hai đường thẳng bị coi là góc rồi thay bằng giao điểm hai đường. Nay chỉ coi là góc khi đường cong nằm sát (dưới 0,35 m) giao điểm; còn lại giữ đường cong thật (điểm dày, làm mượt). Chỉ sửa đoạn cong, cạnh thẳng/vuông giữ như bản 2; áp cho cả 8 phương án. Tự kiểm Ruby thường; CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.2: Gõ chữ chỉ còn 4 font.
- GoChu v1.2.0: [Phúc] chỉ hiện các font Times New Roman, Arial, Montserrat, LHanoienne (Phúc nói '3 font' nhưng kể 4 tên: HIỂU hiện cả 4). Bỏ danh sách toàn bộ font Windows; font nào chưa cài thì ghi '(CHƯA cài)'. CHƯA chạy trên SketchUp/Windows thật.
- LenhMoi dung_8_de_vang.rb bản 2: [Phúc] 'nét cong phải rõ cong, nét thẳng phải rõ thẳng, vuông phải rõ vuông' (cho cả 8 phương án). Số hoá lại viền vàng: đoạn thẳng = đường thẳng thật (cạnh gần ngang/dọc ép đúng ngang/dọc, hai cạnh gần vuông góc ép đúng 90°), góc nối bằng giao hai đường, đoạn cong = điểm dày ~0,26 m và cạnh cong được làm mượt (soft/smooth). Tự kiểm bằng Ruby thường; phần SketchUp CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.1: Gõ chữ hiện danh sách font cài trong Windows.
- GoChu v1.1.0: [Phúc] báo thiếu font LHanoienne trong ô Font (ô gợi ý chỉ lọc theo chữ đang gõ nên chỉ thấy Montserrat). Nay đọc danh sách font đã cài trong Windows (PowerShell, InstalledFontCollection) vào hộp chọn, và báo ngay font gõ vào ĐÃ CÀI hay CHƯA CÀI, kèm tên gần giống. Không có file font LHanoienne trong các kho nên tool không tự nạp font được: phải cài file font vào Windows. CHƯA chạy trên SketchUp/Windows thật.
- LenhMoi dung_8_de_vang.rb: [Phúc] vẽ viền vàng 8 phương án đế mới (ảnh 2 hàng x 4), muốn dựng đế và đặt nguyên khối (khoanh đỏ) lên trên. Hình đế SỐ HOÁ TỪ ẢNH (tỷ lệ 10,5 px/m khớp khối CT_PA1 với ảnh = suy luận), 8 đế + 8 bản sao khối nằm bên phải khối gốc, không sửa/xoá gì. Tự kiểm diện tích chạy được bằng Ruby thường; phần SketchUp CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.37.0: thêm tool Gõ chữ theo font.
- GoChu v1.0.0: [Phúc] muốn gõ chữ theo font tự chọn (Montserrat, LHanoienne...), bấm tạo rồi kéo scale ngay trên màn hình. Hộp thoại nhập chữ, font, cao, dày, đậm/nghiêng, dựng đứng; bấm Tạo thì chữ 3D (add_3d_text, một group) đi theo chuột, bấm để đặt, kéo chuột để scale (đầu phải chữ bám theo chuột), bấm để xong; gõ số = chiều cao chữ mm; Esc huỷ, Ctrl+Z được. Font phải đã cài trong Windows (thiếu font SketchUp tự dùng font khác, không báo). CHƯA chạy trên SketchUp thật; mới kiểm cú pháp Ruby.

## 2026-12-18
- CatMoHinh v1.0.0: [Phúc] muốn tool cắt chia khối chung cư thành 3 phần theo đường vẽ (ảnh đường cam: một đường chính + một nhánh chữ T). Chọn group/component, bấm tool, vẽ đường cắt trên mặt bằng (Enter xong đường, Enter lần nữa để cắt); cắt thẳng đứng trên BẢN SAO làm phẳng, mỗi phần một group *_PhanN, bản gốc chỉ ẩn, Ctrl+Z được. Vẽ đường chính trước, nhánh sau (nhánh chỉ cắt phần chứa nó). Không tạo khớp ghép; bịt mặt cắt là tuỳ chọn thử. Phần tính toán (plan.rb) đã thử bằng Ruby thường (ra đúng 3 phần), phần SketchUp CHƯA chạy trên SketchUp thật.
- KhoiIn3D v1.2.0: [Phúc] muốn nút "giản lược nét" trong tool in 3D để mô hình nhìn như một khối bình thường (ảnh khối chung cư nét chằng chịt). Thêm khung: Tắt nét / Hiện nét lại (chỉ đổi hiển thị: Edges, Profiles, Extension...; lưu giá trị cũ vào model) và Ẩn nét thừa / Hiện lại nét đã ẩn (ẩn cạnh giữa hai mặt cùng phẳng, trong vùng chọn hoặc cả mô hình; chỉ ẩn không xoá, lưu danh sách id để trả đúng, Ctrl+Z được). Nét còn lại sau khi ẩn là suy luận chưa kiểm với mô hình thật. Đã kiểm cú pháp Ruby 2.7, CHƯA chạy trên SketchUp thật.
- ChayFileRb v1.3.0: nút "Dọn file .rb / .dae" (chỉ thư mục tải về; tick chọn; CHUYỂN vào _to_delete, không xoá, không đụng Plugins); thanh % cho file .rb chia bước qua PhucBoTool::ChayFileRb.buoc (file thường không đo được %). Mới thử bằng Ruby mock, CHƯA chạy trên SketchUp thật.

## 2026-12-17
- chu_a_day_du.rb, bo_chong_thay_bao.rb: tìm bao trong file .skp không phụ thuộc tên hay cách gán vật liệu (lỗi thật: "không có bao Component_35").
- chu_a_day_du.rb, bo_chong_thay_bao.rb: thay bao dùng được bao đã dán trong mô hình, đặt bao nằm, luôn báo kết quả.
- LenhMoi chu_a_day_du.rb: một file làm cả dựng khung chữ A (nếu chưa có), thay bao, bấm bỏ chống.
- bo_chong_thay_bao.rb: tự tìm file Sand bags .skp mới nhất trong Downloads, không thấy mới hỏi.
- bo_chong_thay_bao.rb: nạp được file .skp của bản SketchUp mới hơn (allow_newer), lỗi nạp thì vẫn bỏ chống được sau khi chạy lại và bấm Cancel.
- LenhMoi bo_chong_thay_bao.rb: bấm khung nào thì ẩn chống chỗ đó; thay bao tự vẽ bằng bao trong file Sand bags .skp.
- LenhMoi chong_chu_a.rb bản 2: bỏ ghế; bao cát chất lộn xộn, lấy mẫu Sand bags set nếu có trong mô hình.
- LenhMoi chong_chu_a.rb: mọi thanh đứng một kiểu khung chữ A theo 2 ảnh mẫu (chân kép, giằng kẹp, ghế, thanh nối, bao cát), phương án kế bên.
- LenhMoi chong_moi.rb: tự thoát nhóm đang mở, tìm cây chống ở mọi tầng, dựng phương án mới kế bên (thay chong_va.rb).
- LenhMoi chong_va.rb: vá phương án chống đã có: chân cách mép đế 200 mm (ra ngoài), cao 85% -> 15% theo đường cong, chỉ sửa cây còn lại.
- LenhMoi/chong_tu_dong.rb bản 2: chép mọi thứ đang hiện; chỉ ẩn thanh mảnh xiên, không ẩn tấm.
- LenhMoi/chong_tu_dong.rb: tự tìm thanh đứng, chép phương án kế bên, dựng khung chống tam giác thấp dần.
- LenhMoi/chong_chuyen_dan.rb bản 4: thêm kiểu khung tam giác theo ảnh mẫu (thanh sàn, 2 tầng giằng, xiên ngược, thanh nối chân, bao cát), chống thấp dần.
- LenhMoi/chong_chuyen_dan.rb bản 3: chép vật đang chọn sang kế bên rồi dựng chống ở bản chép, bản gốc giữ nguyên; mỗi cây chống và thanh giằng là một group riêng.
- LenhMoi/chong_chuyen_dan.rb bản 2: chân chống ăn theo đế (vẽ mép đế mới theo chống, hoặc chống theo nét mép đế đã bấm).
- LenhMoi/chong_chuyen_dan.rb: cây chống cùng góc, điểm tì nâng dần theo thứ tự bấm thanh đứng.
- Bộ Tool SketchUp v1.36.2: ô tìm nhận thêm từ khoá riêng của tool (@keywords).
- NetNhat v1.0.1: gõ đẹp, tinh tế, x-ray, mờ... là ra.
- Bộ Tool SketchUp v1.36.1: sửa treo dây khi trần có bề dày.
- DayTreo v1.2.1: ẩn cả tấm trần thay vì một mặt; chọn trần bằng tia nhìn; kêu báo khi điểm quá sát trần.
- Bộ Tool SketchUp v1.36.0: treo dây thì trần tự ẩn.
- DayTreo v1.2.0: chọn trần xong trần tạm ẩn để bấm điểm, Esc hoặc Enter thì hiện lại.
- Bộ Tool SketchUp v1.35.0: móc dây treo lên trần.
- DayTreo v1.1.0: chọn trần rồi bấm từng điểm trên vật, dây nối thẳng đứng lên trần; cách chọn nét giữ nguyên.
- Bộ Tool SketchUp v1.34.1: sửa khung gân.
- KhungGan v1.3.1: không nâng tường nữa, chỉ thanh ngang dưới cách sàn; thanh giữa cách đều hai thanh trên dưới.
- Bộ Tool SketchUp v1.34.0: khung gân có khe cách sàn và sửa được thông số ref.
- KhungGan v1.3.0: tường nâng khỏi sàn, thanh đứng chạm sàn; nút Dùng thông số của ref, sửa theo % hoặc mm.
- Bộ Tool SketchUp v1.33.0: sửa lỗi Khung gân bị trống số mặc định.
- KhungGan v1.2.0: mặc định tự tính theo tỷ lệ ảnh ref, bấm là dựng; sửa mất thanh ngang; thêm miếng tam giác ở góc lõm.
- Bộ Tool SketchUp v1.32.0: khung gân làm lại theo đúng ảnh ref.
- KhungGan v1.1.0: 4 thanh ngang (0, 11, 60, 100% từ đỉnh), thanh đứng dừng ở thanh ngang thứ hai và tránh góc gấp.
- Bộ Tool SketchUp v1.31.0: thêm tool Khung gân và chân chống.
- KhungGan v1.0.0: bấm mặt tường dựng khung gân gỗ; kéo đường thành cây chống đến khi Esc.
- Bộ Tool SketchUp v1.30.0: thêm tool Diễn họa nét nhạt.
- NetNhat v1.0.0: nét mảnh xám nhạt, mặt đặc một màu nhạt, bật tắt bóng đổ, trả lại như cũ.
- Bộ Tool SketchUp v1.29.0: sửa lỗi mất mặt sau khi chia.
- VeTrenMat v1.4.0: tự tính từng ô kín và tạo mặt, không dùng find_faces.
- Bộ Tool SketchUp v1.28.0: Vẽ trên mặt đã chọn chia mặt tốt hơn khi nét hụt nhau.
- VeTrenMat v1.3.0: tự dính nét hụt dưới 50 mm, gộp điểm sát nhau để không sinh mặt vụn.
- Bộ Tool SketchUp v1.27.0: sửa lỗi mặt không chia ở Vẽ trên mặt đã chọn.
- VeTrenMat v1.2.0: tính mọi nét đang quét (cả mép mặt), dựng lại thành group mới đã chia; hình cũ được ẩn.
- Bộ Tool SketchUp v1.26.0: Vẽ trên mặt đã chọn thêm phần dời nét lên mặt.
- VeTrenMat v1.1.0: quét mặt và nét rồi bấm tool, nét dời lên mặt và chia mặt; nét cũ được ẩn.
- Bộ Tool SketchUp v1.25.0: thêm tool Vẽ trên mặt đã chọn.
- VeTrenMat v1.0.0: vẽ nét, chữ nhật, tròn chỉ trên mặt phẳng đã chọn.
- Bộ Tool SketchUp v1.24.0: thêm tool Móc dây treo.
- DayTreo v1.0.0: chọn nét, ra đoạn cáp căng có móc treo ở hai đầu.
- Bộ Tool SketchUp v1.23.0: thêm tool Pavilion Yongding.
- PavilionYongding v1.0.0: một nút mở ra 16 công cụ đã làm cho pavilion Yongding (mái gập, cắt thanh, cột, cáp, rọ đá, mặt dựng, chiếu nét).

## 2026-12-14
- Bộ Tool SketchUp v1.22.0: thêm tool Dựng bối cảnh địa hình.
- DungBoiCanh v1.0.0: dán link Google Maps để dựng địa hình, đường, nước, khối nhà; hoặc địa hình từ điểm cao độ CAD.
- LenhMoi/doi_cay_3d.rb: đổi cây 2D CT_cay_ thành cây 3D mẫu đang chọn.
- Bộ Tool SketchUp v1.21.0: thêm tool Chỉnh ống kính (tiêu cự, góc nhìn, dựng thẳng đường đứng).
- OngKinh v1.0.0: bảng tiêu cự / góc nhìn như D5, dựng thẳng đường đứng, trả lại góc cũ.
- LenhMoi/boi_canh_xa.rb: sửa lỗi 'reference to deleted Group' (SketchUp xoá nhóm rỗng khi chốt thao tác; tạo nhóm lúc đổ hình).
- Bộ Tool SketchUp v1.20.0: tool Chạy lệnh mới có danh sách và lịch sử.
- LenhMoi v1.1.0: hiện lệnh mới nhất và lịch sử (tối đa 6), bấm Chạy.
- Bộ Tool SketchUp v1.19.0: thêm tool Chạy lệnh mới của Claude.
- LenhMoi v1.0.0: một nút lấy script mới nhất trên GitHub về chạy, khỏi tải file.

## 2026-12-13
- Bộ Tool SketchUp v1.18.0: tab Extensions có nút Đồng bộ GitHub cho template thanh công cụ.
- MauThanhCongCu v1.1.0: đẩy/kéo template qua kho riêng PluginSketchUp, đăng nhập bằng trình duyệt.
- Bộ Tool SketchUp v1.17.0: thêm tool Dán vào Ruby Console.
- DanChay v1.0.0: chép code rồi bấm là chạy trong Ruby Console, kết quả chép sẵn.
- Bộ Tool SketchUp v1.16.5: cuối bảng hiện cả giờ cập nhật.
- Bộ Tool SketchUp v1.16.4: tắt thanh công cụ không còn sót.
- TatThanhCongCu v1.1.2: tắt mọi thanh plugin, kể cả thanh báo sai là đang ẩn.
- Bộ Tool SketchUp v1.16.3: sửa lỗi cập nhật xong vẫn báo có bản mới hoài.
- Bộ Tool SketchUp v1.16.2: mở file khác vẫn giữ thanh công cụ đã tắt.
- TatThanhCongCu v1.1.1: tắt cả thanh plugin bật trễ.
- MauThanhCongCu v1.0.1: tắt cả thanh plugin bật trễ.
- Bộ Tool SketchUp v1.16.1: cập nhật xong không bật hộp thông báo nữa.
- Bộ Tool SketchUp v1.16.0: template thanh công cụ chuyển vào tab Extensions; phần tùy chọn cuối bảng thu gọn, dòng báo tự ẩn.
- Bộ Tool SketchUp v1.15.1: bỏ nút tắt thanh công cụ ở ngoài, tool vẫn nằm trong bảng.
- Bộ Tool SketchUp v1.15.0: thêm tool Template thanh công cụ, mở SketchUp thì áp lại lựa chọn.
- MauThanhCongCu v1.0.0: tick thanh muốn hiện, lưu/cập nhật template, mang sang máy khác.
- Bộ Tool SketchUp v1.14.0: thanh đã tắt thì tắt tiếp mỗi lần mở SketchUp.
- TatThanhCongCu v1.1.0: tắt lâu dài, bấm lần nữa mới bật lại.
- Bộ Tool SketchUp v1.13.0: thêm nút tắt/bật thanh công cụ plugin cạnh nút Bộ Tool.
- TatThanhCongCu v1.0.0: một bấm tắt hết thanh công cụ của plugin, bấm lại để bật.
- Bộ Tool SketchUp v1.12.1: nút "Cập nhật" khi có bản mới đổi sang xanh lá cho dễ thấy.
- Bộ Tool SketchUp v1.12.0: hai nút "Mở lại file" và "Chạy .rb" ngay trên dải đầu bảng, cạnh nút Hoàn tác.
- KhoiDongLai v1.0.0: một nút lưu file, tắt SketchUp rồi tự mở lại đúng file đang làm.
- Bộ Tool SketchUp v1.11.0: thêm tool Khởi động lại và mở lại file.
- Bộ Tool SketchUp v1.10.1: Gom plugin không còn bỏ sót file nạp bắt đầu bằng "_" (vd. JHS) và plugin "su_" của hãng khác; bỏ D5 (cài bằng bộ cài D5).
- Bộ Tool SketchUp v1.10.0: giao diện trắng tinh tế, chỉ đen trắng xám, bỏ emoji; icon tool vẽ lại thành khối 3D có màu như icon extension.
- Bộ Tool SketchUp v1.9.3: thêm mục "Giới thiệu" trong bảng tool.
- Bộ Tool SketchUp v1.9.2: tab Extensions tự tìm thư mục kho PluginSketchUp (Documents/GitHub, OneDrive, ổ D, E), không phải chọn tay. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.9.1: tab Extensions có thanh phần trăm và danh sách plugin đã chép; 2 nút một chạm "Gom cái mới vào kho" và "Thêm cái còn thiếu" (trùng thì bỏ qua); cập nhật xong bảng tự mở lại. Đã sửa lỗi phải đóng mở bảng mới dùng được tab.
- Bộ Tool SketchUp v1.9.0: thêm tab "Extensions" cho plugin tải ngoài: hiện/tắt thanh công cụ gốc, ghim nút bật tắt lên Thanh Tool nhỏ, gom plugin đã tick vào thư mục kho riêng tư và cài lại ở máy khác. CHƯA chạy trên SketchUp thật.
- Web skp-sang-dae v1.2.0: tải bản tóm tắt .txt cho Claude đọc; tải DAE không nén (.dae.txt); .zip chỉ còn khi cần ảnh vật liệu hoặc nhiều file.
- Web skp-sang-dae v1.1.0: thả nhiều file một lần; tách riêng từng file hoặc gộp một .dae (mỗi mô hình một component, cách nhau 1 m). CHƯA thử nhập vào SketchUp thật.

## 2026-12-12
- Web skp-sang-dae v1.0.0: tool web đổi .skp/.skb sang .dae (chạy trong trình duyệt, không thuộc Bộ Tool cài trong SketchUp). CHƯA thử nhập lại vào SketchUp thật.
- ThepI v1.0.0: tool mới "Thép I": chọn giàn rồi bấm, thay từng thanh bằng thép I 400×200 (xám trắng), giàn cũ chỉ ẩn. Nhận cả giàn dựng bằng dải phẳng. CHƯA chạy trên SketchUp thật.
- TamTron v1.0.4: mặt tròn có nhiều nét bên trong (chia tam giác, hoạ tiết) vẫn ra tâm, lấy theo viền ngoài cùng. CHƯA chạy trên SketchUp thật.
- TamTron v1.0.3: tìm được tâm của vành tròn (mặt trên tường tròn, hai vòng đồng tâm nối nhau). CHƯA chạy trên SketchUp thật.
- DucLoTuong v1.0.0: tool mới "Đục lỗ tường cong": chọn một mặt phẳng vẽ trước tường rồi bấm, đục xuyên tường và dựng má lỗ. CHƯA chạy trên SketchUp thật.
- TamTron v1.0.2: nhận được mặt tròn bị đường thẳng cắt ngang (bỏ qua đỉnh ở chỗ cắt, lấy đường tròn nhiều đỉnh khớp nhất); báo lỗi có ghi số cạnh đang chọn. CHƯA chạy trên SketchUp thật.
- TamTron v1.0.1: sửa lỗi bấm tool báo "syntax error" trên SketchUp 2021 (Ruby 2.7 không hiểu cách viết hàm một dòng). CHƯA chạy trên SketchUp thật.
- TamTron v1.0.0: tool mới "Tâm đường tròn": chọn đường tròn/cung/mặt tròn (kể cả đã vỡ thành đoạn) rồi bấm, đặt điểm dẫn + dấu + tại tâm, hiện đường kính; Ctrl+Z một lần là hoàn tác. CHƯA chạy trên SketchUp thật.

## 2026-12-10
- HoanDoiTang v1.2.1: chép lại bản dựng khối mới nhất (v12: gờ 500 mm, thụt vào ở hốc, gờ đỏ) để khối sau khi hoán đổi giống khối do file .rb dựng. CHƯA chạy trên SketchUp thật.
- HoanDoiTang v1.2.0: bấm khi KHÔNG chọn gì = xoá hẳn các khối chung cư đang ẩn (hỏi xác nhận, Ctrl+Z được, dọn định nghĩa không dùng) cho nhẹ file. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.8.1: tool có dòng `# @keepopen: true` ở đầu file thì bảng KHÔNG tự đóng sau khi bấm (dù ô "Tự đóng bảng" đang bật); các tool khác giữ nguyên. CHƯA chạy trên SketchUp thật.
- HoanDoiTang v1.1.1: đặt @keepopen để bảng giữ mở, đổi liên tiếp nhiều cặp khối.
- HoanDoiTang v1.1.0: đọc được cả khối dựng bằng bản cũ (mặt bằng lấy từ nhóm "thân", số tầng từ tên) nên không còn báo "chưa có dữ liệu"; góc ô kỹ thuật của khối cũ là suy luận. CHƯA chạy trên SketchUp thật.
- HoanDoiTang v1.0.0: tool mới: chọn đúng 2 khối chung cư (do Binh_khoi_Nhi_mat_bang_moi.rb dựng) rồi bấm, hai khối đổi số tầng cho nhau, giữ nguyên chỗ, góc, hướng; khối cũ bị ẩn, không xoá. Khối dựng bằng bản cũ phải dựng lại 1 lần. CHƯA chạy trên SketchUp thật.
- ChayFileRb v1.2.0: nút "Chạy file .rb mới nhất" không thấy file vì máy Phúc lưu tải về ở D:/Tải Về (ảnh hộp Save As), không phải C:/Users/.../Downloads. Tự tìm thêm D:/Tải Về; nút "Chọn thêm thư mục tìm file" (nhớ tối đa 5 thư mục, UI.select_directory); dòng "Đang tìm ở" hiện các thư mục đang quét. CHƯA chạy trên SketchUp thật.
- ChayFileRb v1.2.1: sửa chữ nút tràn ra ngoài ô (ảnh Phúc 10/12): khung là cột flex cao bằng cửa sổ nên nút bị ép mỏng; thêm flex:none cho nút, cuộn dọc khi cửa sổ thấp. SUY LUẬN từ CSS, chưa xem trên SketchUp thật.
- ChayFileRb v1.1.0: nút "Chạy file .rb mới nhất" tìm cả Downloads, Desktop, Documents (và bản OneDrive của chúng), lấy file có giờ sửa mới nhất, hỏi xác nhận kèm thư mục; thêm nút "Xóa lịch sử đã chạy" (chỉ xoá danh sách Chạy lại, không xoá file nào); bỏ biểu tượng emoji trên nút vì nút hiện trống chữ trong ảnh bạn gửi (nguyên nhân là SUY LUẬN: phông emoji). CHƯA chạy trên SketchUp thật.

## 2026-12-09
- TinhGoTreo v2.30.0: khi đã dựng vách trước/sau/trái/phải thì khung KHÔNG dựng thanh biên và thanh đầu nữa (tự bật Vách ván là thanh biên, ô khoá lại); bản tách lớp không còn khung hộp ở giữa trùng với vách đã đẩy ra. Tắt hết vách thì khung có thanh biên như cũ. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.29.0: ô Cao vách gỗ (mm): nhập số chẵn (vd 100) thì ô Cao tự tính = cao vách + tấm gỗ trên + xốp trên (+ đáy nếu có); để trống thì theo ô Cao như cũ. Lưu cả ô cách vách của cục móc. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.28.0: theo bản bạn sửa tay (file xuất_sửa.dae): chế độ Vách ván là thanh biên chỉ giữ vách ngăn giữa như bạn giữ (3 vách ở 341,8 / 683,5 / 1025,3 mm từ mép trong, ngắn hơn bề rộng trong 2 x 9 mm), bỏ thanh biên và 2 thanh đầu; cục móc 25 x 25 x 25 mm, cách vách 9 mm (ô mới), đỉnh cách tấm trên 5 mm, ở 2 góc cạnh treo (mặc định sau); nút Theo khung dựng tay đặt 5 vách (3 giữa) và cục 25. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.27.0: (1) 2 cục móc đặt ở cạnh treo chọn được (mặc định cạnh sau = phía trên bản đồ), không còn cố định ở đầu trái; (2) ô Vách ván là thanh biên: chỉ dựng vách ngăn giữa, không dựng thanh biên và thanh sát vách nên khi tách lớp không còn thanh thừa ở vị trí cũ; vách ngăn cách tim đều với 2 vách đầu (khung 1400: 2 vách giữa ở 452,7 và 914,3 mm). Nút Theo khung dựng tay đặt luôn bb 9, bh 82, 4 vách. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.26.0: hình xem trước vẽ lại theo kiểu tách lớp như bản dựng trong SketchUp (xốp trên, gỗ trên, vách gỗ, thanh đỡ trong, xốp vách, cục móc); bấm tên lớp thì chỉ hiện lớp đó, bấm lại hoặc nút Tất cả để hiện đủ, giữ Shift/Ctrl để chọn nhiều lớp. Khoảng tách lấy từ các ô tách lớp. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.25.0: ô Mối ghép (trái, phải, trước, sau): cạnh nào tick thì không bọc xốp, dùng khi cắt mô hình thành nhiều mảnh rồi ghép lại (mảnh trái tick phải, mảnh giữa tick trái và phải, mảnh phải tick trái). Gỗ tự lấp tới mép số nhập. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.24.0: bản tách lớp theo kiểu bạn trình bày: gỗ mặt trên nâng thẳng đứng 600 mm, xốp mặt trên nâng 925 mm (ô chỉnh được; lấy từ file .dae trình bày: nâng 597 và 923 mm), vách và xốp vách vẫn dang ra ngang, bản lắp ráp đặt bên cạnh. Xốp mặt trên màu be nhạt. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.23.0: nút "Theo khung dựng tay" (gỗ 9 mm, xốp vách 3 mm, xốp mặt trên 6 mm, không đáy), ô Xốp trên và 2 cục móc treo (gỗ vuông ở 2 góc trong một đầu, cạnh chỉnh được). Đo từ file .dae bạn dựng tay. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.22.0: ô Xốp bọc ngoài (trái, phải, trước, sau, mm) và Tách lớp khi dựng. Xốp nằm TRONG số nhập khi số nhập là kích thước ngoài (khung gỗ nhỏ lại), dựng thành 4 tấm xốp riêng, có trong Dàn phẳng. Tách lớp = thêm 1 bản bên cạnh: xốp và vách gỗ ra ngoài, lớp chèn nâng lên, khung gỗ ở giữa. CHƯA chạy trên SketchUp thật.
- CayMoHinh v1.2.0: 4 tông màu (xanh non, xanh đậm, trắng nhạt, trắng hoàn toàn) và nút đổi tông cây đã đặt. CHƯA chạy trên SketchUp thật.
- CayMoHinh v1.1.0: cây đúng tỷ lệ 1/N (nhập tán và chiều cao thật), 3 cỡ chẵn mm, tán và cành không chạm cây khác, thân dán dưới tán, bảng đếm vật liệu để làm thật. CHƯA chạy trên SketchUp thật.
- CayMoHinh v1.0.0: tool mới "Cây mô hình": thay cây đang chọn (hoặc mọi cây giống nó) bằng cây kiểu sa bàn (tán đĩa mỏng xanh bán trong, cành cong, xen cành khô), cây cũ chỉ ẩn; rải cây lên mặt đang chọn. CHƯA chạy trên SketchUp thật.
- Bộ Tool SketchUp v1.8.0: tool đã ghim 📌 gom lên nhóm "Đã ghim" ở đầu bảng, xếp theo thứ tự ghim; bỏ ghim thì về nhóm cũ. CHƯA chạy trên SketchUp thật.

## 2026-12-08
- Bộ Tool SketchUp v1.7.2: sửa lỗi một việc chạy lặp và thông báo hiện hàng loạt: hẹn giờ giờ chạy đúng một lần (mot_lan.rb).
- ChayFileRb v1.0.1: người dùng báo thả file .rb thì thông báo hiện liên tục. Nguyên nhân: hẹn giờ không dừng nên file chạy lại khi hộp thoại đang mở. Nay chạy đúng một lần và khoá chạy chồng. CHƯA chạy trên SketchUp thật.
- GiamLag v1.0.1: không còn chạy lặp khi có hộp thoại.
- DoVatLieu v1.10.1: không còn chạy lặp khi có hộp thoại.
- KhoiPhucVatLieu v1.1.1: không còn chạy lặp khi có hộp thoại.
- TuongGachCong v1.8.1: không còn chạy lặp khi có hộp thoại.
- MatBangXien v1.7.2: không còn chạy lặp khi có hộp thoại.
- TuLuu v1.1.1: không còn chạy lặp khi có hộp thoại.
- XuatDAE v1.3.0: sửa lỗi xuất xong file mà SketchUp vẫn đứng ở "Đang xuất DAE": file đã đầy đủ thì không xuất lại; hiện đang thử lần mấy; xong thì mở luôn thư mục, bỏ hộp hỏi cuối; ghi nhật ký %TEMP%\PhucXuatDAE\nhatky.txt. CHƯA chạy trên SketchUp thật.
- KhoiIn3D v1.1.0: người dùng muốn xem trước trong SketchUp rồi mới xuất. Nút "Xem trước" dựng khối đặc ngay phía trên dãy gốc (bản cũ chỉ ẩn, không xoá); cắt thử ngang, dọc, bằng (chỉ cắt bản xem trước); xuất STL thành nút riêng. CHƯA chạy trên SketchUp thật.
- KhoiIn3D v1.0.0: tool mới "Khối đặc để in 3D": chọn một dãy nhà, đổ đặc bên trong, giữ ban công và mái, làm dày chi tiết mỏng tới 1 mm, bỏ chi tiết vụn, dính khe giữa hai hàng, xuất STL (mm) cho Bambu Studio. Không sửa mô hình. CHƯA chạy trên SketchUp thật.

## 2026-12-07
- TinhGoTreo v2.21.1: người dùng báo 'cứ bấm chọn rồi nhập số lại từ đầu, lưu lựa chọn trước đó'. LỖI: lúc mở tool, onload gọi calc() và calc() ghi trạng thái MẶC ĐỊNH đè lên bản đã lưu trước khi Ruby kịp gửi lại (ready -> loadState). Sửa: cờ LOADED, chỉ lưu sau khi loadState chạy (Ruby luôn gọi loadState, null nếu chưa có); lưu thêm ô giá tấm (qp_sheet). Thử node+jsdom: mở lại tool giữ đúng Dài, Rộng, dày, giá, bảng nhanh. Nguyên nhân là SUY LUẬN từ đọc code, chưa tái hiện trên SketchUp thật. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.21.0: người dùng muốn 'bảng: nhập 3 số đo, khối lượng riêng, ra số tiền và khối lượng, thêm vào tool để xuất ra bản vẽ gỗ'. Khung 'Bảng tính nhanh' trong tool: mỗi dòng nhập tên, dài, rộng, dày, số lượng, khối lượng riêng (kg/m³), đơn giá (đ/m³) -> ra m³, kg, tiền và tổng; nút Thêm dòng, Lấy từ tool (điền sẵn tấm và thanh đang tính), lưu cùng trạng thái; in thêm vào tờ 2 của bản vẽ lắp. Đã thử node+jsdom (38,9 kg, 414.720 đ khớp tay). HIỂU (suy luận, chưa hỏi lại): đơn giá theo m³. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.20.1: người dùng gửi ảnh báo giá có nền xanh và nói 'toàn bộ là trắng đen nha'. Báo giá (trang in PDF) và Excel đổi sang trắng đen: viền đen, tiêu đề cột và dòng nhóm in đậm có đường kẻ, không nền màu, ghi chú đen; Excel bỏ nền xám của tiêu đề. Bản vẽ đã trắng đen từ v2.20.0 (dải khung ở sơ đồ cắt là xám nhạt). Đã chụp thử trang báo giá bằng Chrome. CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.20.0: người dùng gửi ảnh bản vẽ tủ quần áo mẫu và nói 'xuất bản vẽ trong 1, 2 trang, dàn ra như vầy, trắng đen đánh số chú thích như kiến trúc'. Viết lại drawingHtml: 2 tờ A3 ngang trắng đen (thay 4 tờ có màu). Tờ 1: mặt đứng, mặt bằng 1 (có tấm trên), mặt bằng 2 (bỏ tấm trên, thấy khung, có chuỗi kích thước khoảng cách thanh đỡ), mặt cắt 1-1, chi tiết 1 (góc vách), chi tiết 2 (mép trên và lớp chèn), ghi chú, bảng cấu kiện đánh số, khung tên; mỗi hình có tỷ lệ riêng (tự chọn tỷ lệ chuẩn), đường kích thước gạch xiên, nét gạch chéo cho mặt cắt (tấm, gỗ khung, foamex chấm, thạch cao nét thưa), ký hiệu số tròn chỉ về bảng cấu kiện. Tờ 2: sơ đồ cắt trắng đen (dải khung màu xám), bảng vít, trình tự lắp (suy luận của Claude). Hộp thoại tạo SVG bằng ES5, chỉ trang HTML mở bằng trình duyệt mới dùng pattern SVG. Đã in thử bằng Chrome ra đúng 2 trang A3. Mặt cắt chọn qua tâm một thanh đỡ (hoặc giữa dài). CHƯA làm: vít vẽ trong mặt cắt, khung tên có logo/người vẽ, DXF/DWG. CHƯA chạy trên SketchUp thật (chỉ thử Chrome).
- TinhGoTreo v2.19.0: (1) người dùng chụp ảnh dàn phẳng bị đè số đo và nói 'dàn cho thẳng thớm ra': dàn phẳng đổi từ MỘT hàng ngang (dài hàng chục mét, số đo chồng lên nhau) sang các hàng song song canh thẳng mép trái, xếp từ trên xuống, cách nhau 420 mm cỡ thật, cách riêng giữa nhóm tấm/khung/lớp chèn, nhãn một dòng nằm trên chi tiết, số đo dài nằm dưới và số đo rộng bên phải. (2) người dùng muốn Excel để tự kiểm tra, 'ngay trong tool luôn': nút 'Xuất Excel kiểm tra' (checkRows/exportCheck trong dialog.html, export_check/xlsx_pack trong main.rb; xlsx_bytes dùng chung xlsx_pack, thêm kiểu số 0,00 và tiêu đề nền xám, fullCalcOnLoad): mục 1 số nhập, mục 2 phủ mép, mục 3 kích thước ngoài, mục 4 từng tấm (công thức Excel đặt cạnh số tool, cột OK/LỆCH), mục 5 khung, mục 6 số tấm tối thiểu, mục 7 giả định. Đã mở bằng LibreOffice tính lại, mọi dòng OK. (3) SỬA LỖI tìm ra khi đối chiếu: khối lượng khung ghép từ tấm trước đó tính theo khối lượng riêng gỗ khung (420) trong khi báo giá tính theo tấm (750); nay khung ghép dùng khối lượng riêng tấm ở mọi chỗ (khung 22,5 kg thành 40,3 kg trong ví dụ 2400x1200x100; tải kiểm vít tăng theo). CHƯA chạy trên SketchUp thật (UI.savepanel, add_3d_text, Dimension).
- TinhGoTreo v2.18.0: người dùng: 'từ mô hình đó vẽ dàn ra từng cấu kiện phẳng ra trên SU thẳng hàng luôn'. Nút 'Dàn phẳng từng cấu kiện' (build_flat trong main.rb, dùng chung dữ liệu với nút Dựng): mỗi tấm, mỗi thanh (dải ghép từng lớp), lớp chèn nằm phẳng trên mặt đất, xếp một hàng thẳng đặt phía trước khối đế (theo hướng khối), cách nhau và chừa chỗ cho nhãn, có số đo dài + rộng (Dimension) và nhãn chữ 3D (số thứ tự, tên, dài x rộng x dày); đổ vật liệu như bản dựng. Thanh: dài = cạnh dài, rộng = chiều cao thanh, dày = cạnh nhỏ (khớp dải cắt trong sơ đồ cắt). Thử Ruby mock (5 chi tiết, kích thước đúng), CHƯA chạy trên SketchUp thật (add_3d_text, Dimension chưa kiểm).
- TinhGoTreo v2.17.0: người dùng hỏi 'cả đống thanh cần dùng mà chỉ liệt kê mặt trên cùng, các thanh khác cắt từ đâu' (ảnh sơ đồ cắt chỉ có mặt trên, 1 tấm). LỖI: sơ đồ cắt và số tấm chỉ tính tấm ốp, thanh khung ghép không được xếp. Sửa: thanh khung ghép bị tách thành dải (số lớp × số thanh, dài = chiều dài thanh, rộng = cao thanh) rồi xếp CHUNG với tấm ốp (Tinh.plan nhận p.extra; màu vàng 'khung'); số tấm, hao hụt và tiền tấm (mục A) đã gồm dải khung, các dòng thanh khung ở mục B ghi 'đã tính trong tiền tấm' (trước đó tính theo diện tích dải, nay bỏ để khỏi tính 2 lần); khung gỗ nguyên thì hiện bảng chiều dài cưa. Khối lượng tấm ốp không còn cộng dải khung (khung tính riêng). Cách xếp theo hàng đơn giản (giả định). Thử node+jsdom (ví dụ 2400×1200×100: 3 tấm thay vì 1), CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.16.0: người dùng: 'xuất thêm bản vẽ kích thước từng cấu kiện, bản vẽ kiến trúc để lắp'. Nút 'Xuất bản vẽ lắp (A3, PDF)' mở trang HTML khổ A3 ngang trong trình duyệt (hộp In, chọn Lưu thành PDF): tờ 1 hình chiếu tổng thể có ghi kích thước (mặt bằng, mặt đứng trước, mặt đứng bên, trục đo) + mặt bằng khung đỡ có kích thước và khoảng cách tim; tờ 2 chi tiết từng cấu kiện (mã T tấm, K khung, số lượng, kích thước, độ dày, số lớp ghép) + bảng liệt kê; tờ 3 sơ đồ cắt tấm; tờ 4 bảng vít + trình tự lắp gợi ý (suy luận của Claude). Chưa có xuất DXF/DWG cho CAD, chưa có mặt cắt chi tiết mối góc. Thử jsdom + in PDF bằng Chrome (4 trang), CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.15.3: người dùng: 'kèm giá ốc vít luôn'. Ô 'Vít, đ/con' để trống thì tự ước: 60.000 đ/kg (vít gỗ đen 4 mm, 1 kg: siêu thị ốc vít 65.000, Kim khí Hiệp Thảo 58.000, Daisan 57.750, tra 07/12/2026) chia số con/kg (Chiaki ghi M4x35 khoảng 594 con/kg; cỡ khác tính theo tỉ lệ chiều dài là SUY LUẬN), vít 45 mm khoảng 130 đ/con; bảng ghi rõ 'giá ước'. Nhập số vào ô thì dùng số của bạn. Thử node/jsdom, CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.15.2: người dùng: 'tính giá vít, hoặc chỉ ghi là giá gỗ'. Không tìm được giá vít ở TP.HCM có nguồn nên không điền số; khung tổng tự đổi nhãn 'TỔNG GIÁ GỖ (chưa gồm vít, foamex, ...)' khi các mục phụ chưa có giá, chỉ cảnh báo đỏ khi thiếu giá tấm/khung; Excel và PDF dùng cùng nhãn. Thử node/jsdom, CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.15.1: người dùng: 'cho tôi số tiền tổng, số kg tổng'. Khung báo giá có dòng nổi TỔNG TIỀN và TỔNG KHỐI LƯỢNG (kg) ở đầu và cuối bảng; kg = tấm ốp + khung (khung ghép tính theo khối lượng riêng của tấm), chưa tính vít, foamex, thạch cao; Excel và PDF có thêm các dòng kg. Thử node/jsdom + Ruby, CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.15.0: (1) THÔNG TIN VẬT LIỆU: dưới ô 'Loại tấm' và 'Gỗ làm khung' có mục ℹ bấm mở ra: khối lượng, Janka, uốn, độ bền, gia công, dùng cho, dùng khi nào, ưu điểm, nhược điểm, điểm 0–5, giá (lấy từ du-lieu-go.json của kho Kiến thức kiến trúc, điểm và 'dùng khi nào' là đánh giá của Claude). (2) ĐƠN GIÁ VÀ BÁO GIÁ (mục 5): nhập giá tấm (tự điền An Cường 410.000 cho MDF 18, 795.000 cho ván ép 18 khi khớp), giá khung đ/m³, hao hụt cắt dải, vít, foamex/thạch cao đ/m², công khác, VAT; bảng từng linh kiện: kích thước, số lượng, đơn giá, thành tiền, tổng, nhắc mục thiếu giá. Xuất Excel .xlsx (tự ghi file, có công thức) và PDF (mở trang báo giá trong trình duyệt, chọn Lưu thành PDF). Thử node/jsdom, mở .xlsx bằng openpyxl, in PDF bằng Chrome; CHƯA chạy trên SketchUp thật (UI.savepanel, UI.openURL chưa thử).
- TinhGoTreo v2.14.0: người dùng: 'độ dày phải tương đương, không thì phải thể hiện ghép mấy tấm lại'. Thêm 'Thanh đỡ làm từ': Ghép từ tấm (mặc định) hoặc Gỗ thanh nguyên. Ghép: số lớp = làm tròn(rộng nhập / dày tấm), bề rộng thật = số lớp x dày tấm (50 với tấm 18 -> 3 lớp = 54 mm, báo lệch), mỗi lớp dựng thành miếng riêng 'lớp i/n'; khung, vít, bảng tính dùng bề rộng thật. Độ bền vẫn theo thông số khung (giả định). Chưa áp cho lớp chèn và tấm dày nhiều lớp. Thử node/jsdom, CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.13.0: SỬA: ô 'Thụt mặt trên xuống' và các ô 'Lớp chèn' (foamex, thạch cao) trước đây tự ẩn khi chọn 'Trùm lên' nên người dùng không thấy chỗ nhập; nay LUÔN hiện, gõ số lớn hơn 0 mà đang 'Trùm lên' thì tự chuyển sang 'Lọt trong 4 vách'. THÊM ô 'lớp khác' (tự gõ tên + độ dày, ví dụ Foamboard) cho vật liệu chèn khác. Đã thử node/jsdom, CHƯA chạy trên SketchUp thật.
- TinhGoTreo v2.12.0: (1) NÚT BẬT/TẮT từng chi tiết: Mặt trên, Vách trước/sau/trái/phải, Đáy, Thanh biên, Thanh đỡ chạy ngang, Lớp chèn (rê chuột xem gợi ý nên có hay không, là suy luận của Claude); tắt khung thì vít vào khung cũng bỏ. (2) Chọn MÀU/VẬT LIỆU dựng trong SketchUp riêng cho TẤM (theo loại tấm hoặc chọn màu) và cho KHUNG (theo loại gỗ khung, giống tấm, hoặc chọn màu). Lý do: tấm và khung vốn là 2 vật liệu khác nhau nên trước đây tô 2 màu khác nhau.
- TinhGoTreo v2.11.0: danh sách 'Loại tấm' và 'Gỗ làm khung' có đủ các loại gỗ và ván trong trang Tra gỗ (MDF, HDF, ván ép, MFC, OSB, cao su, thông, sồi, tần bì, óc chó, teak, merbau, poplar, balsa, basswood, thông ngâm tẩm): chọn là điền khối lượng riêng của loại đó và dựng vật liệu theo màu loại đó. Loại chưa có khối lượng riêng (gỗ ghép thanh, gỗ nhựa) để tự nhập. Gỗ khung ngoài C24/C16: lấy độ bền theo C16 (thận trọng), vì chưa có cấp riêng.
- TinhGoTreo v2.10.0: THÊM 4 HÌNH KIỂU GÓC GIAO ngay trong tool (bấm hình để chọn): A tấm trên trùm lên vách; B tấm lọt, vách ngang (theo Dài) chạy suốt; C tấm lọt, vách dọc (theo Rộng) chạy suốt; D như B và thụt mặt trên 14 mm. Kiểu C là chức năng mới: tấm trái/phải dài ra che đầu tấm trước/sau, vít cạnh đứng đổi chiều theo. Hình là vẽ minh họa, không phải ảnh chụp.
- TinhGoTreo v2.9.1: ĐẦU VÍT CHÌM, mặt trên ngang mép gỗ, không lồi ra (trước đó đầu nhô 1,3 lần bán kính). Đầu vít nằm sâu vào trong tấm; chỉ cao hơn mặt gỗ 0,05 lần bán kính (khoảng 0,1 mm) để mặt không nhấp nháy.
- TinhGoTreo v2.9.0: SỬA LỖI v2.8.0 (bảng 'số đo để đối chiếu' bị mất khi làm gọn, dialog không tính ra kết quả). (1) Số Dài/Rộng/Cao nhập là kích thước NGOÀI của hộp gỗ (đã gồm độ dày tấm; chọn được 'khối bên trong' như cũ): nhập 2400×1200×100 ra đúng 2400×1200×100, không còn 2436/118. (2) Ô 'Thụt mặt trên xuống' nổi bật (viền cam) + ô 'Lớp chèn: foamex, thạch cao' (dày mm): báo vừa khít/còn trống/vượt so với hố thụt, bỏ trống ô thụt thì lấy bằng tổng lớp; dựng thêm group 'Lớp chèn' (từng lớp một khối). (3) Kiểm tra VÍT theo mô hình Johansen kiểu EN 1995-1-1 (nhổ hoặc cắt, chọn nhóm vít): % sử dụng, số vít tối thiểu, SỐ AN TOÀN thực và số cần đạt = hệ số tải × γM / kmod, kèm cơ sở và giả định. (4) Vít vẽ có ĐẦU tròn nhô ra mặt tấm nên nhìn thấy.
- TinhGoTreo v2.8.0: (1) GỢI Ý SỐ THANH TỐI THIỂU để đạt uốn, cắt, võng với mặt cắt đang nhập, ghi ngay dưới kết quả kiểm tra (kèm khoảng cách tim lớn nhất) hoặc báo không số nào đạt thì tăng mặt cắt/giảm tải. (2) GỌN giao diện: số thanh ngang/dọc chung một dòng, ô vít chung một dòng, kết quả vít thu thành một dòng bấm xem chi tiết, ghi chú dài chuyển vào chú thích khi rê chuột, rút ngắn nhãn.
- TinhGoTreo v2.7.1: (ghi nhầm: bản này CHƯA đổi giao diện, chỉ tăng số phiên bản; phần gọn giao diện nằm ở v2.8.0).
- TinhGoTreo v2.7.0: SỬA chiều cao (nhập 100 ra 118 vì tấm trên trùm lên cộng thêm 18). Thêm ô 'Tấm mặt trên': 'Lọt trong 4 vách' (mặc định, cao tổng = số nhập) hoặc 'Trùm lên trên' (kiểu cũ), và ô 'Thụt mặt trên xuống, mm' để chừa hố chèn foamex, đắp thạch cao. Khung đỡ và vít tự hạ xuống theo; vít mới: vách bắt vào mép tấm trên.
- TinhGoTreo v2.6.0: ghi SỐ ĐO KIỂM TRA lên mô hình dựng ra (ô 'ghi số đo lên mô hình', mặc định bật): group 'Số đo kiểm tra' có kích thước Dài/Rộng/Cao tổng thể, Dài × Rộng từng tấm và độ dày; số do SketchUp đo từ hình thật. Trong tool có 'Bảng số đo để đối chiếu' (khối đế, kích thước ngoài, từng mặt, khung) kèm số chia theo tỷ lệ 1/N.
- TinhGoTreo v2.5.0: (1) ô SỐ THANH NGANG (chạy theo Dài X) và SỐ THANH DỌC (chạy theo Rộng Y), tính cả thanh biên, tối thiểu 2, 0 = tự tính; thay cho ô 'Số thanh đỡ' của v2.4.0; khi đã gõ thì bỏ qua ô hướng và khoảng cách tim. (2) Mục 'Liên kết: vít': tính số vít, chiều dài (khoảng 2,5 lần dày tấm, làm tròn lên cỡ thông dụng), khoảng cách, theo 4 loại mối (cạnh đứng giáp mí, mép tấm trên/đáy xuống tấm vách, tấm trên xuống khung, tấm vách vào khung), kèm cách liên kết (khoan mồi, chìm đầu, keo) và dựng vít (thân trụ đơn giản, group 'Vít') vào mô hình, tối đa 1200 con.
- TinhGoTreo v2.4.0: nhập thẳng SỐ thanh đỡ (tính cả 2 thanh ở đầu; 0 = tính theo khoảng cách tim, khi nhập số thì ô khoảng cách không còn bắt buộc) và, ở chế độ lưới, SỐ thanh dài. Khe giữa 2 thanh phải > 0, quá dày thì báo không tính được.
- TinhGoTreo v2.3.1: SỬA LỖI góc ghép sai (tấm trái/phải/trước/sau bị đẩy ngược vào trong khối, hở bậc và lệch ở góc, người dùng gửi ảnh): mỗi tấm và thanh giờ dựng bằng hộp 6 mặt, mặt trước hướng ra ngoài, không còn dùng pushpull. Toạ độ các tấm kiểm lại: khớp phẳng ở mọi góc (top/front/back/left/right, dày 18).
- TinhGoTreo v2.3.0: nút Dựng đặt cụm tấm + khung KẾ BÊN khối đế (dọc trục X riêng của khối, có ô tick bỏ để dựng đè lên) và tự đổ vật liệu gỗ (tấm: 'Gỗ tấm (tool Tính gỗ)' màu gỗ sáng; khung: 'Gỗ khung (tool Tính gỗ)' màu gỗ đậm). Mới chỉ có màu, chưa có ảnh vân gỗ.
- TinhGoTreo v2.2.0: chọn HƯỚNG thanh đỡ (tự động / chạy ngang theo X / chạy dọc theo Y / lưới ngang + dọc có ô khoảng cách thanh dọc); kết quả ghi rõ hướng và số thanh đỡ + thanh dài; thông số bắt buộc có viền cam và dấu *, ô thiếu hoặc bằng 0 viền đỏ kèm dòng 'Thiếu thông số bắt buộc'. Chế độ lưới chỉ kiểm thanh đỡ ngắn, thanh dài chưa kiểm.
- TinhGoTreo v2.1.0: tính độ dày từng tấm khi ghép thực tế: mỗi tấm nhô ra ngoài khối đúng bằng độ dày, mặt trên/đáy và trước/sau phủ qua mép tấm kế bên, tấm trái/phải nằm giữa (hết hở góc); số tấm, diện tích, khối lượng, hình trục đo và phần dựng vào mô hình đều theo kích thước đã cộng dày; có dòng 'Kích thước ngoài sau khi ốp'.
- TinhGoTreo v2.0.1: tấm gỗ trong hình trục đo thành màu vàng hơi trong suốt (cam nhạt cho mảnh cắt) để thấy thanh đỡ bên dưới.
- TinhGoTreo v2.0.0: gọn lại và thêm KHUNG ĐỠ. Hình trục đo sắp tấm + thanh biên + thanh đỡ (có tách lớp), kết quả rút còn tấm cần mua, khối lượng, số thanh, kiểm tra uốn/cắt/võng, lực mỗi móc; thông số gỗ/hệ số gom vào mục nâng cao, sơ đồ cắt chi tiết thu gọn; nút dựng cả tấm lẫn khung vào mô hình. SỬA LỖI ĐO: bỏ kích thước, chữ, đường dựng khỏi hộp bao (trước đó ra 3202×2740 thay vì 2400×1200); sửa chữ chồng '0×0' trên sơ đồ cắt và bỏ dấu chấm phân cách nghìn.
- TinhGoTreo v1.1.0: đo và dựng theo TRỤC RIÊNG của khối (group/component đang chọn), nên khối xoay nghiêng vẫn ra đúng 2400×1200… thay vì hộp bao phình ra theo trục mô hình; các tấm dựng xoay đúng hướng khối. Chọn nhiều vật vẫn đo theo trục mô hình và có báo trong tool.
- TinhGoTreo v1.0.0: tool mới Tính gỗ dàn tấm và khung treo. Đo khối đế đang chọn (kèm tỷ lệ 1/N), ô nhập khổ tấm/dày/khối lượng riêng/khe/hao mạch cưa; dàn tấm từng mặt (tự chọn chiều đặt ít mảnh), xếp mảnh lên tấm để ra số tấm, hao hụt, sơ đồ cắt, khối lượng; kiểm tra dầm khung treo (uốn, cắt, võng, lực mỗi điểm treo, gợi ý tiết diện) theo EN 338 C16/C24; nút dựng các tấm vào mô hình. Nguồn và giả định ghi trong tool.
- XuatDAE v1.2.0: bấm tool hỏi Có (xuất khối ra .dae) / Không (xuất file chữ thiết lập để gửi Claude đọc). Phần xuất file chữ chuyển từ LuuGiaoDien sang đây, dùng lại hàm đọc đăng ký của LuuGiaoDien.
- LuuGiaoDien v1.2.2: bỏ khung và nút xuất cho Claude (người dùng: không để chung với template), chỉ còn lưu/nạp giao diện.
- Bộ Tool SketchUp v1.7.1: mục "🗑 Thùng rác" (tool đã xoá, có Lấy lại) luôn hiện ở cuối bảng, kể cả khi trống, kèm hướng dẫn.
- LuuGiaoDien v1.2.1: file xuất cho Claude có thêm danh sách tool đã xoá (thùng rác + đã loại hẳn).
- LuuGiaoDien v1.2.0: sửa lỗi mất chữ (UI.inputbox làm mất dấu tiếng Việt trong danh sách chọn) bằng bảng riêng; thêm nút "Xuất cho Claude đọc": một file chữ gom phiên bản SketchUp, tool, extension, thanh công cụ/khay/phím tắt (bỏ giấy phép, thay tên người dùng).
- Bộ Tool SketchUp v1.7.0: tự cập nhật khi mở SketchUp (ô "Tự cập nhật khi mở SketchUp", mặc định bật): 5 giây sau khi mở tự kiểm tra GitHub, có bản mới thì tải và nạp luôn, không cần bấm; báo bằng thanh trạng thái và một dòng khi mở bảng. Lỗi mạng thì im lặng.
- Bộ Tool SketchUp v1.6.0: (1) ghim tool 📌 lên "Thanh Tool" nhỏ chỉ có icon (cửa sổ nhỏ kéo đặt chỗ nào cũng được, nhớ vị trí, tự mở lại khi mở SketchUp); (2) ô "Tự đóng bảng khi chạy tool" (mặc định bật) để khỏi phải tắt 2 cửa sổ; (3) nút ↩ Hoàn tác chuyển thành dải mảnh ở mép trên, đẩy nội dung xuống, không còn che ô tìm kiếm.
- LuuGiaoDien v1.0.0: tool mới "Lưu giao diện SketchUp": lưu thanh công cụ, khay Tray, phím tắt (đăng ký Windows đã lọc bỏ phần nhạy cảm + 2 file json) thành thư mục kèm NapGiaoDien.bat để chép sang máy khác.
- DoiTyLe v1.1.0: thêm khung "⚡ Nhanh": chọn vật rồi thu nhỏ thẳng về 1/N (mặc định 1/150), không cần nhập cạnh a; vật đang ở 1/1 (hoặc 1/M tự nhập); chọn mặt/cạnh rời thì tự gom group; nhớ số lần trước.
- XuatDAE v1.1.1: sửa hộp thoại lỗi hiện 2 lần (hẹn giờ bị SketchUp gọi lại khi hộp thoại mở): dừng hẹn giờ ngay khi chạy + khoá chạy lại.
- MatBangXien v1.7.1: cùng lỗi hẹn giờ ở hộp thoại "Đã xuất … Mở thư mục?", sửa tương tự.
- XuatDAE v1.1.0: sửa lỗi "SketchUp không xuất được file DAE": thử lần lượt 4 cách (đủ tuỳ chọn, chỉ vùng chọn, không ảnh, xuất qua thư mục tạm tên không dấu rồi chép về); báo đã dùng cách nào và đường dẫn khi vẫn lỗi.
- DoVatLieu v1.10.0: thêm nhóm mẫu "Kính / Mica" (kính trong, xanh nhạt, xanh lục, khói xám, mờ; mica trong, sữa, đen mờ, cam, xanh dương) có độ trong suốt (alpha).
- KhoiPhucVatLieu v1.1.0: chặn khi chọn nhầm báo cáo của BẢN LỖI (quá nhiều mặt dùng vật liệu nhầm); hộp thoại luôn hiện số mặt trong báo cáo, số mặt nhầm trong mô hình đang mở, kể cả khi ra 0 để chẩn đoán.
- KhoiPhucVatLieu v1.0.0: tool mới "Khôi phục vật liệu từ báo cáo": chọn file …_BaoCao_goc.json của bản gốc, trả lại vật liệu cũ cho các mặt đang bị đổ nhầm một vật liệu (so hình dạng từng nhóm); tự lưu bản dự phòng, hỏi xác nhận, nhóm đã đổi hình so với bản gốc giữ nguyên.
- BaoCaoVatLieu v1.0.0: tool mới "Báo cáo vật liệu (chỉ đọc)": bấm một nút, gõ nhãn (goc/loi), xuất <tên file>_BaoCao_<nhãn>.txt và .json cạnh file .skp ghi mỗi vật liệu dùng cho bao nhiêu mặt từng tấm; không sửa mô hình.
- Bộ Tool SketchUp v1.5.0: nút "↩ Hoàn tác" và "↪" tự hiện ở góc trên phải MỌI bảng của Bộ Tool (kể cả bảng này), bấm là hoàn tác 1 bước như Ctrl+Z, dùng khi Ctrl+Z không ăn vì đang bấm trong bảng.
- DoVatLieu v1.9.0: ô "Chỉ đổ người, giữ nguyên mọi thứ khác" (mặc định bật khi nhận diện người: tường, nền... không bị đổi); tự lưu bản dự phòng <tên file>_TruocKhiDo/TruocKhiDo.skp trước mỗi lần đổ; sửa: chỉ hủy thao tác khi tool đang mở thao tác (tránh hoàn tác nhầm bước trước).
- DoVatLieu v1.8.0: thêm vật liệu mẫu có ảnh map thật "Đất nung đỏ (ảnh map)" (nhóm "Ảnh map" trong Thư viện mẫu, ảnh người dùng gửi, ô vân rộng ~0,8 m).
- DoVatLieu v1.7.0: ô xem trước của vật liệu có ảnh vân là ảnh map thật (SketchUp vẽ ảnh nhỏ, gửi dần từng đợt 10 cái); sửa ô xem trước bị phủ sọc chéo che màu.
- DoVatLieu v1.6.0: ô "Nhận diện hình người, đổ màu riêng" (chọn màu cho người, nút "Đếm thử người nhận diện được"): nhận theo tên có chữ nguoi/people/person/man/woman hoặc component quay về camera cao 1,0–2,2 m; phần còn lại đổ vật liệu chính, cây vẫn được chừa.
- DoVatLieu v1.5.0: thêm "Thư viện mẫu" (thép, phun sơn, phun hạt màu, bảng màu gồm màu đất nung): bấm ô màu là tạo vật liệu trong mô hình; danh sách vật liệu có ô màu xem trước bên cạnh tên, vật liệu có ảnh vân có dấu ▦.

## 2026-12-05
- Bộ Tool SketchUp v1.4.0: nút "✎ Sửa" để xoá tool vào "🗑 Thùng rác" (giữ 30 tool, lấy lại được; quá 30 thì tool cũ nhất chuyển vào _to_delete).
- SuaThanhGo v1.0.0: tool mới "Sửa 1 thanh gỗ": bấm thanh, gõ số mới, chỉ thanh đó đổi tại chỗ; chữ và dim cũ được ẩn, không xoá.
- Bộ Tool SketchUp v1.3.0: mỗi tool có icon màu riêng (tools/<Id>/icon.svg).
- ChayFileRb v1.0.0: tool mới "Chạy file .rb (kéo thả)": thả file vào bảng là chạy, hiện kết quả và lỗi.
- Scale2Diem v1.0.0: tool mới "Scale ảnh theo 2 điểm": bấm 2 điểm trên ảnh/group, gõ kích thước thật (mm/cm/m).
- TuLuu v1.1.0: mặc định giữ một bản sao tên có giờ, đè bản cũ; mỗi lần Ctrl+S cũng cập nhật bản này.
- GhiChu v1.0.0: tool mới tắt, bật, xoá chữ ghi chú và đường kích thước theo vật đang chọn hoặc cả mô hình.
- Bộ Tool SketchUp v1.2.0: tự khởi động tool Tự lưu khi mở SketchUp nếu đang bật.
- TuLuu v1.0.0: tool mới "Tự lưu 5 phút": lưu bản sao có ngày giờ (tuỳ chọn lưu đè), không tự xoá.
- DoVatLieu v1.4.0: hàng nút vật liệu dùng gần đây (có ô màu), bấm để chọn nhanh.
- DoVatLieu v1.3.0: ô gõ tìm vật liệu (không cần dấu).
- DoVatLieu v1.2.0: thêm nút "Hút vật liệu" (bấm vào mặt mẫu trong mô hình).
- DoVatLieu v1.1.0: sửa lỗi đổ một phương án làm các bản copy khác đổi theo (mặc định chỉ đổi vật đang chọn).
- HuongVan v1.2.0: chỉnh vân trên vật đang chọn không còn làm đổi các bản copy khác.
- DoVatLieu v1.0.0: tool mới "Đổ một vật liệu" cho vật đang chọn hoặc cả mô hình, đi sâu group/component, chừa cây người.
- HuongVan v1.1.0: kéo chuột trong mô hình để chỉ hướng vân; hỏi lại khi sắp chỉnh hơn 500 mặt.
- HuongVan v1.0.0: tool mới "Chỉnh hướng vân": xoay vân các mặt đang chọn về cùng góc, nối liền mạch, lấy góc từ cạnh, gộp vật liệu.
- GiamLag v1.0.0: tool mới "Giảm lag": chế độ dựng nhẹ, ẩn cây người, soi component và ảnh vật liệu nặng, trả như cũ.
- SuaLoiCat v1.0.0: tool mới "Sửa lỗi cắt hình": lùi camera, tắt/bật mặt cắt, chọn vật lạc xa, trả góc nhìn, lưu scene.
- TuongGachCong v1.8.0: thêm bảng kích thước gạch và mạch vữa (mô hình + thật), hình chi tiết có số đo, bảng cắt theo chiều dài; sửa mạch ngang cho đúng bằng số nhập.
- TuongGachCong v1.7.0: thêm kiểu "Rỗng xen hàng" (hàng viên dọc liền nhau, hàng viên ngang đặt thưa, mạch thẳng cột), chọn 1 hoặc 2 lớp dọc, nút mẫu ★.
- TuongGachCong v1.6.0: thêm 3 kiểu hở theo ảnh Brick Studies: đan hở (2 viên dọc + 1 ngang), lưới lỗ vuông một lớp, dải xoi lỗ thông gió; ô chỉnh khe hở; 3 mẫu bấm sẵn.
- TuongGachCong v1.5.0: xếp nhiều tầng (mỗi tầng một chiều cao, kiểu xây, độ thụt), thêm kiểu xen dài ngắn cùng hàng (Flemish), dãy vòm nhọn ở chân tường, hình xem trước mặt đứng ngay trong tool, 2 mẫu sẵn.
- SoVoiNguoi v1.0.0: tool mới "So với người (mang vác)" trong nhóm Kiến thức kiến trúc › 324 Praxis: đo vật, so với người, ước tính cân nặng, số người khiêng, qua cửa, đặt hình người cạnh vật.
- DoiTyLe v1.0.0: tool mới, đo cạnh a, so kích thước gốc ra tỷ lệ 1/?, scale vật đang chọn về 1/N (giữ bản gốc).
- TuongGachCong v1.4.0: bảng tính hiện cạnh gốc, cạnh mini và tỷ lệ 1/? của từng cạnh viên gạch.
- XuatDAE v1.0.0: tool mới "Xuất khối chọn ra DAE" (nhóm Xuất file): chọn khối rồi bấm, xuất riêng phần đang chọn, không cần chép sang file mới; hỏi có kèm ảnh vật liệu không.
- MatBangXien v1.7.0: chọn kiểu "Vẽ tay chì" hoặc "Bút bi xanh" thì tự xoay mặt bằng 45° và đổ thẳng xuống; chọn lại "Như ref" thì trả về xoay 0°, đổ xuống phải.
- TuongGachCong v1.3.0: thêm nút "Xếp theo đường đã chọn": chọn các cạnh chân tường (cong, thẳng, vòng tròn) trong mô hình, tool xếp gạch so le ngay tại chỗ theo bề dày và chiều cao đã nhập; tường cũ giữ nguyên.
- TuongGachCong v1.2.0: thêm ô "Kiểu xây" theo cách thợ xếp thật: 3 dọc 1 ngang (mặc định), 5 dọc 1 ngang, 1 dọc 1 ngang (kiểu Anh), toàn ngang (hợp tường cong), toàn dọc; hàng ngang quay đầu gạch ra mặt tường để khoá các lớp.
- TuongGachCong v1.1.0: gạch lớp trước và lớp sau so le đều nửa viên suốt đường cong (trước đây mạch bị trôi, có chỗ trùng); viên lớp trong được gọt ngắn hơn, tool ghi chiều dài viên từng lớp.
- TuongGachCong v1.0.0: tool mới "Tường gạch cong (mô hình)" (bản demo): nhập tường thật (bán kính, bề dày 400, cao, góc cung, 360 là vòng tròn), gạch thật 180×80×40 và tỷ lệ (mặc định 1/3); tự tính viên cắt, gọt bề rộng cho khít bề dày, xếp so le theo đường cong, đếm viên nguyên, viên cắt ngắn và số gạch cần mua.
- Hướng dẫn cài (HuongDan.txt): rút còn 5 bước, thêm mô tả tool Tường gạch cong.

## 2026-11-26
- MatBangXien v1.6.0: bớt nguy cơ SketchUp treo/sập với mô hình nặng: tự lưu file trước khi Dựng và trước khi Xuất (tắt được bằng ô "Tự lưu file…"); khi xuất thì ẩn tạm phần còn lại của mô hình, tắt bóng đổ, xuất xong hiện lại như cũ; trước khi Xuất PDF báo số mặt phải vẽ và hỏi lại, khuyên dùng PNG nét 1× vì an toàn hơn.
- MatBangXien v1.5.0: có khung tiến độ dưới đáy hộp thoại khi Dựng / Xuất PNG / Xuất PDF: đang làm bước nào (ví dụ "Bước 2/5: Chép mô hình"), thanh chạy, số giây đã chạy, vòng xoay báo đang bận; xong thì báo "✓ Xong" màu xanh, lỗi thì báo đỏ kèm lý do; thanh trạng thái dưới đáy SketchUp cũng ghi bước đang làm; khi đổi thông số hiện "Đang cập nhật bản xiên…".
- Bộ Tool SketchUp v1.1.0: lúc cập nhật hiện đang tải bao nhiêu file (cả trên thanh trạng thái SketchUp).
- MatBangXien v1.4.0: nét tinh hơn khi xuất: PNG có ô "Nét khi xuất" (mặc định Tinh, mảnh 1×, trước đây SketchUp tự nhân đôi độ dày nét khi xuất ảnh lớn); thêm nút "Xuất PDF vector" (phóng to bao nhiêu nét vẫn mảnh, độ dày nét thường và nét cắt chỉnh bằng mm); kiểu "Như ref" mặc định nét mảnh hơn.
- Bộ Tool SketchUp v1.0.0: bộ tool SketchUp giống bộ Photoshop: cài 1 file BoToolSketchUp.rbz, mở bảng (Extensions > Bộ Tool SketchUp hoặc nút trên thanh công cụ) là thấy mọi tool, có ô tìm kiếm (gõ không dấu được), chia nhóm, mô tả, phiên bản, bấm là chạy; nút "⬇ Cập nhật" tải bản mới của bảng và mọi tool về ngay, tool mới thêm sau cũng tự hiện.
- MatBangXien v1.3.0: chuyển vào Bộ Tool SketchUp (mở từ bảng tool, cập nhật chung bằng nút của bảng); bản cài riêng cũ tự được tắt.
- MatBangXien v1.2.0: chuyển sang kho riêng BoToolSketchUp (chỉ chứa tool SketchUp, chia sẻ cho người khác không kèm tool Photoshop). Cài lại file .rbz một lần, từ nay cập nhật bằng nút trong hộp thoại như cũ.
- MatBangXien v1.1.0: tự cập nhật như panel Photoshop: mở công cụ là tự kiểm tra, có bản mới thì hiện khung "🔔 Có bản mới", bấm "⬇ Cập nhật ngay" rồi tắt mở lại SketchUp; link "Kiểm tra cập nhật" để kiểm tra tay. (khi còn ở kho BoToolPhotoshop)
- MatBangXien v1.0.0: plugin SketchUp mới (cài bằng file MatBangXien.rbz): biến mô hình thành ảnh mặt bằng xiên kiểu axonometric: chọn cao độ cắt (gõ số, bấm vào mô hình, hoặc nhiều tầng), góc xiên 15–75° hay tự gõ, hướng đổ, xoay mặt bằng; 8 kiểu hiển thị (nền đen cắt trắng như ref, vẽ tay chì, bút bi xanh...), xuất PNG. (khi còn ở kho BoToolPhotoshop)
