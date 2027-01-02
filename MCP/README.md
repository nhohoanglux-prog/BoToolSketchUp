# MCP gọn cho SketchUp, Revit, AutoCAD, Photoshop (3.0, 01.01.2027)

Claude Desktop làm việc trên file đang mở bằng MỘT công cụ (`bim`) và lệnh tắt, mỗi việc một dòng, nên tốn rất ít token.

## Cài
1. Claude Desktop (Windows): Settings > Extensions, cài `botool-mcp.mcpb` bản 3.0 (thay bản cũ), khởi động lại.
2. SketchUp: Bộ Tool > "Cập nhật ngay" > bật "Cầu nối Claude (MCP)" (đang bật thì tắt rồi bật lại).
3. Revit 2021+: xem `Cong-cu/Revit/README.md` ở kho Kiến thức kiến trúc.
4. AutoCAD (bản đầy đủ, không phải LT) và Photoshop: không cài gì thêm, chỉ cần mở phần mềm và file.
5. Làm trên bản sao. Cho phép từng lần khi Claude hỏi.

## Nhắn thế nào
"SketchUp: dựng phòng 6x4 m, tường 200 cao 3300, 4 cột 220, sàn mái". "AutoCAD: vẽ lưới trục 6000". "Photoshop: đổi tên layer đang chọn thành Nền".
Muốn sửa "cái này": chọn nó rồi nhắn "cái đang chọn". Việc hay lặp thì thêm "lưu thành lệnh tên ...".

## Để rẻ nhất
- Mỗi việc một chat mới (lịch sử chat bị tính lại ở mỗi lượt).
- Trong chat làm việc, tắt các connector khác (Gmail, Drive...): mô tả của chúng cũng bị tính token.
- Dùng Sonnet, tắt extended thinking.
- Gộp nhiều việc vào một tin nhắn.
- Việc lặp: bấm nút "Lệnh đã lưu" trong SketchUp/Revit, 0 token.

## Giới hạn
- `lo` (khoét cửa) trong SketchUp chỉ áp cho tường dựng bằng lệnh `tuong`; Revit áp cho tường bất kỳ.
- AutoCAD/Photoshop chỉ chạy trên Windows; chưa có nút lệnh đã lưu trong phần mềm (gọi `@tên` qua chat).
- Đã thử bằng phần mềm giả lập. CHƯA chạy trên phần mềm thật.

Đóng lại file cài: `sh MCP/dong_goi_mcp.sh` (cần kho BoToolPhotoshop đặt cạnh kho này).

## Dùng với Antigravity CLI (agy), không tốn token Claude (02.01.2027)
Nguồn: https://www.antigravity.google/docs/cli/mcp
1. Cần Node và `agy` đã đăng nhập. Giải nén `botool-mcp.mcpb` (là file zip) vào `Documents\BoToolMCP`.
2. Sao lưu rồi GỘP mục này vào `%USERPROFILE%\.gemini\config\mcp_config.json` (đổi đường dẫn theo máy):
   `{"mcpServers":{"botool":{"command":"C:\\Program Files\\nodejs\\node.exe","args":["C:\\Users\\<tên>\\Documents\\BoToolMCP\\server\\index.mjs"]}}}`
3. Kiểm: `agy mcp list` thấy `botool`.
4. Mở SketchUp, bật "Cầu nối Claude (MCP)", mở `agy` (hoặc file `Ve SketchUp.bat` trên Desktop), gõ: "dùng botool, dựng phòng 6x4 m". Khi agy xin phép thì bấm đồng ý; không dùng cờ tự duyệt.

Bản cập nhật gói `.mcpb` mới thì giải nén lại vào `Documents\BoToolMCP`. Mới thử lệnh đọc, chưa thử cho agy vẽ.

## ai-phu: Antigravity hỏi thêm Groq, Gemini, Claude (02.01.2027)
Giải nén, bấm đúp `ai-phu/CaiDat.bat`, mở lại Antigravity, gõ: `hỏi ai-phu ...`. Khóa mã hóa ở `%APPDATA%\BoTool\khoa` (mỗi hãng một khóa). Claude là API tính tiền, không tự gọi. Mới tự kiểm bằng giả lập, CHƯA chạy trên Windows.
