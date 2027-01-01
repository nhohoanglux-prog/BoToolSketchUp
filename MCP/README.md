# MCP gọn cho SketchUp và Revit (2.0, 01.01.2027)

Claude Desktop làm việc trên mô hình đang mở, chỉ 2 công cụ (`chay`, `lenh`) nên tốn ít token. Mỗi phần mềm một "đầu cắm" (bảng `APPS` trong
`claude-desktop/server/index.mjs`); AutoCAD, Photoshop sau này thêm một dòng ở đó và viết phần trong phần mềm.

## Cài
1. SketchUp: mở Bộ Tool, "Cập nhật ngay", bấm tool "Cầu nối Claude (MCP)" để bật.
2. Revit 2021 trở lên: làm theo `Cong-cu/Revit/README.md` trong kho Kiến thức kiến trúc (phần Revit nằm ở đó).
3. Claude Desktop: Settings > Extensions, cài `botool-sketchup.mcpb` (bản 2.0 thay bản cũ), khởi động lại app.
4. Mở chat mới, gõ: "tóm tắt mô hình đang mở trong SketchUp". Cho phép từng lần. Làm trên bản sao.

## Dùng
- Nhắn bằng tiếng Việt. Muốn sửa "cái này, cột kia": chọn nó trong phần mềm rồi nhắn "cái đang chọn".
- Việc hay lặp thì thêm "lưu thành lệnh"; lần sau bấm tool "Lệnh đã lưu" (SketchUp) hoặc nút cùng tên (Revit), không tốn token.
- Mỗi lệnh lùi bằng một lần Ctrl+Z. Mỗi việc mở một chat mới cho đỡ token.
- Điện thoại: dùng Claude Cowork, máy ở nhà phải mở Claude Desktop và phần mềm (chưa thử).
- Lệnh đã lưu và nhật ký: `%APPDATA%\BoToolSketchUp\mcp\` (Revit: thư mục con `revit`).

Đóng lại file cài: `npx @anthropic-ai/mcpb pack MCP/claude-desktop MCP/botool-sketchup.mcpb`.
Đã thử: máy chủ MCP + SketchUp/Revit giả lập. Bản 2.0 CHƯA thử trên máy thật.
