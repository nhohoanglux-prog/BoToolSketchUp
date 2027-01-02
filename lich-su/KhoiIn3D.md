# KhoiIn3D – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

## Tool "Khối đặc để in 3D" (tools/KhoiIn3D, module PhucBoTool::KhoiIn3D)

v1.0.0 (2026-12-08): người dùng in sa bàn quy hoạch 1/1000, Bambu Lab A1, đầu phun 0,4. Yêu cầu: bên trong các tầng đặc (in rỗng

bằng infill), bên ngoài giữ viền/gờ/ban công nhô, mỏng hơn 1 mm thì làm dày, vụn thì bỏ, mái giữ nguyên, khe giữa hai hàng trong

dãy dính liền, mỗi dãy một khối. core.rb = Ruby thuần (voxel 0,2 mm, mỗi hàng X là 1 số nguyên): align -> voxelize -> solidify

(bịt khe, loang ngoài trời, lấp khe theo Y ở 30–70% bề sâu, làm dày) -> triangles (lưới kín) -> STL nhị phân. Các ngưỡng là SUY LUẬN.

Hạn chế: bậc ô 0,2 mm trên mặt nghiêng; lỗ trống rộng hơn ô "Bịt lỗ" thì bên trong không đặc; phần làm dày có thể phình ra 0,4 mm.

Thử Ruby + mock, CHƯA chạy trên SketchUp thật (face.mesh, savepanel).

v1.1.0 (2026-12-08): người dùng muốn thấy trong SketchUp ("show" = SU, SUY LUẬN) và cắt thử trước, xuất STL sau. build_preview (add_faces_from_mesh, group nâng lên trên dãy gốc), cut (section plane trong group), save_stl dùng lưới đã tính. Chiều giữ/bỏ của mặt cắt CHƯA kiểm chứng (có nút Đảo phía).
