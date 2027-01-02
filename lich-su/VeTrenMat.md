# VeTrenMat – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

VeTrenMat v1.0.0 (2026-12-17): [Phúc] muốn tool chỉ vẽ trên mặt phẳng đã chọn, tránh vẽ sang mặt khác. Điểm = InputPoint nếu nằm trên mặt, không thì tia nhìn cắt mặt phẳng; mặt phải ở ngữ cảnh đang mở. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.1.0 (2026-12-17): [Phúc] vẽ nét trên mặt mà mặt không chia, muốn quét hết là nét dời lên mặt; gộp vào tool này (không tạo tool mới). SUY LUẬN nguyên nhân: nét lệch khỏi mặt phẳng. Hỏi thẳng góc / theo hướng nhìn; nét cũ ẩn; đầu nét cách mép < 5 mm thì dính mép. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.2.0 (2026-12-17): [Phúc] đã chạy 1.1.0 thật, chọn Có mà mặt không chia (ảnh: nhiều mặt chồng, nét xuyên mặt). Lỗi: 1.1.0 chỉ lấy nét rời và không cắt nét đã có mặt. Nay gom mọi nét, cắt hết chỗ giao, dựng trong group mới, ẩn hình cũ. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.3.0 (2026-12-17): [Phúc] gửi .dae tấm thật (42 x 27 m): mặt chồng nhau, đỉnh cách cạnh 8-32 mm. Nâng ngưỡng dính 5 -> 50 mm, thêm weld. Muốn thử lại: lấy cạnh tam giác từ DAE chạy snap/cut/weld. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.4.0 (2026-12-17): [Phúc] chạy thật, sau khi chia bị mất mặt (ảnh). SUY LUẬN find_faces bỏ sót; đổi sang loops() tự dò ô kín rồi add_face. CHƯA chạy trên SketchUp thật.
