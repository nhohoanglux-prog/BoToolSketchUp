# Cầu nối Claude (MCP gọn) – đặc tả (30.12.2026)

## Làm gì, vì sao
Claude Desktop làm việc trên mô hình đang mở mà tốn ít token: chỉ 2 công cụ (gói có sẵn trên mạng có 40 công cụ).
Xong khi: bật trong bảng Bộ Tool, Claude Desktop chạy được đoạn Ruby và gọi lại được lệnh đã lưu.

## Kế hoạch
- SketchUp: tool `CauNoiMCP` (server 127.0.0.1:9877, có token mới mỗi lần bật, mỗi lệnh một bước Ctrl+Z, ghi nhật ký).
- Claude Desktop: `MCP/claude-desktop` đóng thành `.mcpb`, Node thuần, không thư viện ngoài.
- Công cụ: `ruby` (chạy, có thể lưu thành lệnh), `lenh` (liệt kê, gọi theo tên).
- Giữ nguyên: mọi tool khác. Sửa chung: `launcher.rb` thêm tự bật khi mở SketchUp (nếu đã chọn).
- Rủi ro: chạy Ruby tuỳ ý trên máy. Giảm: chỉ trong máy, token, tắt mặc định, Claude Desktop hỏi trước mỗi lần.
- Lệnh lưu ở `%APPDATA%/BoToolSketchUp/mcp/lenh/`; ghi đè thì bản cũ chuyển vào `_to_delete`.

## Việc
- [x] Cầu nối Ruby  - [x] Máy chủ MCP + .mcpb  - [x] Thử với SketchUp giả lập  - [ ] Thử trên SketchUp thật (Nho)
