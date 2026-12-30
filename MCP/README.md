# MCP gọn cho SketchUp (30.12.2026)

Claude Desktop làm việc trên mô hình SketchUp đang mở, chỉ 2 công cụ (`ruby`, `lenh`) nên tốn ít token.

## Cài (làm một lần)
1. Trong SketchUp: mở Bộ Tool, bấm "Cập nhật ngay".
2. Bấm tool "Cầu nối Claude (MCP)" (nhóm Kết nối), chọn Yes nếu muốn tự bật mỗi lần mở SketchUp.
3. Trên cùng máy: mở app Claude Desktop, vào Settings > Extensions, cài file `botool-sketchup.mcpb`.
4. Mở chat mới, gõ: "liệt kê lệnh SketchUp đã lưu". Khi được hỏi cho phép, bấm cho phép từng lần.
5. Làm thử trên bản sao của file .skp.

## Dùng
- Nhắn việc bằng tiếng Việt. Việc hay lặp thì thêm "lưu thành lệnh"; lần sau chỉ gọi tên lệnh.
- Mỗi lệnh lùi bằng một lần Ctrl+Z. Mỗi việc nên mở một chat mới để đỡ tốn token.
- Lệnh đã lưu và nhật ký: `%APPDATA%\BoToolSketchUp\mcp\`.

Nguồn mã: `MaNguon/phuc_botool/tools/CauNoiMCP/main.rb`, `MCP/claude-desktop/`. Đóng lại file cài: `npx @anthropic-ai/mcpb pack MCP/claude-desktop MCP/botool-sketchup.mcpb`.
CHƯA thử trên SketchUp thật.
