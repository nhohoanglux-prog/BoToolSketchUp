# Đoạn CLAUDE.md đã gộp/thay (02.01.2027), chỉ để tra

## 🔴 CHỌN MODEL (Phúc, 26.12.2026, thay bản 14.12)
- **Chỉ dùng Sonnet** (kể cả khi mở luồng mới hay giao việc cho subagent). Không dùng Opus, Haiku hay model khác.
- Ngoại lệ duy nhất: chính Phúc tự chọn hoặc yêu cầu model khác.
- AI không tự đổi được model của đoạn chat: chat đang chạy model khác mà Phúc không chọn thì nhắc 1 dòng để đổi.

## [Phúc 2026-12-14] KHÔNG BẮT PHÚC TẢI FILE
Mỗi script .rb làm riêng cho Phúc: thêm file `LenhMoi/<ten_khong_dau>.rb` và chèn một mục vào ĐẦU `LenhMoi/danh_sach.json` ({file, ten, ngay}), giữ tối đa 6 mục (mục cũ rời danh sách), đẩy lên main; Phúc bấm tool "Chạy lệnh mới của Claude" rồi bấm Chạy (không cần cập nhật bộ). Script phải chạy lại được sau khi hoàn tác. Kho CÔNG KHAI: không đưa dữ liệu riêng vào script. Vẫn viết Ruby 2.7, chạy ruby -c.
