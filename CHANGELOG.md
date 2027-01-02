# Nhật ký cập nhật – BoToolSketchUp

Dòng dạng `- Bộ Tool SketchUp v<phiên bản>: ...` (bảng) hoặc `- <TênThưMụcTool> v<phiên bản>: ...` (tool); bảng hiện dòng này trong khung "Có bản mới".

## 2027-01-02
- MCP ai-phu: bộ cài ưu tiên Desktop\CLAUDE\BoToolMCP nếu có.
- MCP ai-phu: thêm OpenRouter (model free); bộ cài chạy được ngay trong thư mục đã cài.
- MCP ai-phu: thêm ai-phu.zip để tải từ web (/tai-bo/ai-phu).
- MCP/ai-phu 1.0.0: Antigravity hỏi Groq, Gemini (free) và Claude (API trả phí, chỉ khi chọn) bằng khóa trong %APPDATA%\BoTool\khoa.

## 2027-01-02
- MCP/README.md: cách nối Antigravity CLI với cầu nối SketchUp.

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

(Dòng cũ hơn: lich-su/CHANGELOG-cu.md)
