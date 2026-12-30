# Diễn họa nét nhạt 1.1.0: góc trục đo và style (30.12.2026)

[Nho] học cách "tụ" kiểu isometric của ảnh 1 (nhiều lựa chọn); ảnh 2, 3, 4 làm style diễn họa, tự chỉnh tiếp được; để chung trong tool diễn họa.

## Đọc ảnh ref (số đo từ ảnh là SUY LUẬN)
| Ảnh | Góc cạnh nền so với ngang | Góc dựng (xoay / độ cao) | Mặt | Nét | Bóng | Thứ SketchUp style không làm được |
|---|---|---|---|---|---|---|
| 1 | -13° và 71° | 16° / 55° | (chỉ lấy góc) | | | |
| 2 | -11° và 71° | 15° / 49° | xám rất nhạt | mảnh, xám | gần như không | cây, chấm, cá, hatch chéo |
| 3 | ±27° | 45° / 31° | xám nhạt | rất nhạt | mềm | hạt nhiễu, cây, người |
| 4 | ±30° | 45° / 35,3° (isometric) | trắng, khối chính xám | đen mảnh | đậm | cây, đường đồng mức, người |

Ảnh ref đều là phép chiếu song song (nét đứng vẫn đứng, không có điểm tụ).

## Cách làm
Camera song song của SketchUp: xoay a, độ cao e. Trục X trên màn hình lệch atan(tan a · sin e), trục Y atan(sin e / tan a).
Style = rendering_options + shadow_info; không sửa hình, không sửa vật liệu. "Trả lại như cũ" trả cả style và camera.

## Giới hạn
CHƯA chạy trên SketchUp thật. Độ đậm sáng tối từng style là ước lượng, cần chỉnh trên mô hình thật.
