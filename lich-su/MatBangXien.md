# MatBangXien – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

## Tool "Mặt bằng xiên" (tools/MatBangXien, module PhucBoTool::MatBangXien)

v1.6.0: NGƯỜI DÙNG BỊ SKETCHUP SẬP (BugSplat) lúc chuẩn bị Xuất PDF với mô hình cả khu trường (nặng); nguyên nhân CHƯA rõ

(có thể hết bộ nhớ khi export vector, hoặc khoá option PDF). Thêm: autosave(p) (model.save nếu modified, file chưa lưu thì hỏi)

trước Dựng và Xuất; hide_others/show_others ẩn tạm mọi entity cấp ngoài trừ bản xiên khi xuất (luôn hiện lại trong finish của

run_steps); tắt bóng đổ; PDF hỏi lại kèm face_count (đếm mặt, dừng ở 300.000) và khuyên PNG nét 1×. Đã hỏi cấu hình máy.

v1.5.0: build/export chạy qua run_steps (Dựng: 5 bước; Xuất: 1 bước mỗi cao độ + trả cao độ + kiểm tra), khung tiến độ.

v1.4.0 (2026-11-26): NGƯỜI DÙNG ĐÃ CHẠY ĐƯỢC trên SketchUp thật (ảnh nền đen nét trắng ra đúng), phàn nàn nét dày, muốn

nét tinh gọn + xuất rõ (PDF). write_png: write_image thêm scale_factor (ô "Nét khi xuất", mặc định 1; SketchUp 2019.2+

mặc định nhân nét 2× khi xuất ảnh lớn; khoá CHƯA kiểm chứng, lỗi thì xuất lại không có khoá). write_pdf: model.export PDF

với khoá Exporter Options Windows (match_screen_* false, line_width/line_width_section = mm/25.4 Float, full_scale false);

cần SketchUp Pro; CHƯA kiểm chứng màu nền/tô cắt trong PDF. Preset "Như ref" giờ profile 1, cutw 2, depth 0.

v1.3.0 (2026-11-26): chuyển vào Bộ Tool, bỏ khối tự cập nhật riêng và menu riêng; link "Mở Bộ Tool SketchUp" trong hộp thoại.

Lịch sử: v1.2.0 (2026-11-26): chuyển từ kho BoToolPhotoshop (thư mục 3_SketchUp) sang kho này; người dùng phải gỡ bản cũ và

cài lại .rbz một lần (bản v1.1.0 cũ trỏ cập nhật về kho Photoshop, nay đã xoá thư mục đó). CHƯA chạy trên SketchUp thật.

Người dùng: SketchUp 2021, kiến trúc, muốn ảnh mặt bằng xiên

(plan oblique) như ref: nền đen, phần cắt trắng, nét mạnh nhạt, có hạt; thêm ref vẽ tay (nền giấy, nét chì mảnh,

mặt bằng xoay 45°, đổ thẳng xuống, cắt nét đậm, bút bi xanh). Phiên bản ở dòng @version đầu main.rb.

Cách làm (main.rb): add_group(vùng chọn) → copy → explode (bản gốc giữ nguyên), bản sao (attribute phuc_mbx/copy)

đặt lệch sang phải ox; transformation = shear quanh zmin (zaxis = (-k·cosθ, -k·sinθ, 1)) × xoay quanh tâm;

section plane riêng trong group (attribute cut) ở zc, pháp tuyến (0,0,-1) (ô "Lật" nếu ngược, CHƯA kiểm chứng chiều);

RenderMode 1 (Hidden Line: mặt tô màu nền) + SectionCutFilled/SectionDefaultFillColor, Profiles, Depth cue, Fog;

camera song song từ trên, view.zoom; xuất view.write_image, nhiều cao độ ";" → mỗi cao độ 1 PNG. "Trả lại như cũ"

khôi phục rendering options + camera + mặt cắt đang bật. Hộp thoại UI::HtmlDialog dialog.html (ES5), lưu thông số

Sketchup.write_default('PhucMatBangXien','params'). Hạt ảnh làm bằng tool Photoshop HatAnh.jsx.

MatBangXien v1.7.0: preset chi/butbi đặt rot 45, dir xd; ref đặt rot 0, dir xp.

CHƯA làm: nét run kiểu tay, vân giấy và hạt ngay trong SketchUp (đang dùng tool Photoshop HatAnh), tự thêm người/cây;
