# CauNoiMCP – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

## Cầu nối Claude (MCP gọn) – tools/CauNoiMCP + MCP/ (2026-12-30)

[Nho] muốn MCP tốn ít token hơn .rb: tự làm, chỉ 2 công cụ (`ruby` có save_as, `lenh`), server 127.0.0.1:9877 + token mới mỗi lần bật, lệnh lưu ở %APPDATA%/BoToolSketchUp/mcp/lenh (bản cũ vào _to_delete). Giữ mô tả công cụ NGẮN, không thêm công cụ nếu `ruby`/lệnh lưu làm được. Đổi MCP/claude-desktop thì tăng version trong manifest.json + index.mjs rồi đóng lại .mcpb. Đã thử: MCP SDK client + SketchUp giả lập; CHƯA chạy trên SketchUp/Claude Desktop thật. Đặc tả: dac-ta/cau-noi-mcp.md.

MCP 2.0 (01.01.2027): [Nho] chốt A+B. Một .mcpb cho SU + Revit (công cụ `chay`, `lenh`), Revit ở KienThucKienTruc Cong-cu/Revit/BoTool.extension (pyRevit). Lệnh có sẵn: tools/CauNoiMCP/lenh_san/. Tool LenhDaLuu = lệnh thành nút. CHƯA chạy trên SU/Revit thật.

MCP 3.0 (01.01.2027): [Nho] muốn rẻ nhất, cả AutoCAD và Photoshop. MỘT công cụ `bim(app, v, code, save_as)`, lệnh tắt mỗi dòng một việc (SU: CauNoiMCP/viec.rb, Revit: lib/viec.py, cùng cú pháp). AutoCAD/Photoshop qua COM (MCP/claude-desktop/server/com.mjs), Photoshop lấy từ kho BoToolPhotoshop MCP/photoshop.jsx; đóng gói bằng MCP/dong_goi_mcp.sh. Giữ mô tả công cụ NGẮN (hiện ~1000 ký tự); cú pháp AutoCAD/Photoshop chỉ gửi khi gọi v="?".
