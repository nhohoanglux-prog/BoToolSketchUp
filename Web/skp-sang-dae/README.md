# Đổi SKP/SKB sang DAE (tool web)

Chạy ở: trang "Kiến thức kiến trúc" > Công cụ > Đổi SKP sang DAE
(https://claude.ai/artifact/G3MbL2ECZ2xzELxfNaMurm#skp). File không gửi đi đâu, xử lý ngay trong trình duyệt.

- Nhiều file một lần: tách riêng (mỗi mô hình một thư mục trong .zip) hoặc gộp một .dae (mỗi mô hình một component, cách nhau 1 m).
- Tải được: bản tóm tắt `.txt` cho AI đọc (`summary.js`), DAE không nén đuôi `.dae.txt` (trang không cho tải đuôi `.dae`), hoặc .zip.
- `dae.js`: đọc bằng openskp 1.8.0 (MIT, bên thứ ba), tự xuất COLLADA 1.4.1. `worker.js`, `ui.js`: chạy nền và giao diện.
- Sửa: `npm install && npm run build`, đăng `dist/skp2dae.js`, `dist/skp-worker.js` lên trang ở đường dẫn `tool/`.
- Tự kiểm: `node test.mjs <file.skp ...>`.
- Giới hạn: không xuất cạnh rời; bỏ đối tượng đang ẩn; mỗi mặt chỉ giữ một phía vật liệu; ảnh TIFF/GIF/TGA bị bỏ;
  kết quả CHƯA được kiểm bằng cách nhập lại vào SketchUp thật.
