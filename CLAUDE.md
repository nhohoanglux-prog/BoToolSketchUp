# BoToolSketchUp – ghi chú cho Claude

⛔🔴 **LUẬT ĐỎ (Phúc, 13.12.2026):** mặc định Phúc đã chạy file mới nhất AI giao (trừ khi Phúc nói chưa); cái Phúc không nhắc = đã OK, không đụng, không dựng lại; bản sau chỉ làm đúng cái được nhắc (.rb là file vá). Bản đầy đủ: kho KienThucKienTruc `He-thong/quy-tac/luat-do-chi-sua-cai-duoc-nhac.md`.

Đọc file này thay vì đọc lại lịch sử chat dài.

## LƯU Ý HÀNG ĐẦU (người dùng yêu cầu 2026-12-09)
**LUÔN XUẤT RA FILE `.rb`** để người dùng bỏ vào SketchUp (tool "Chạy file .rb"). Không giao `.dae` hay định dạng khác thay cho `.rb`,
trừ khi người dùng tự yêu cầu. Trước khi giao phải kiểm file chạy được với cỡ mô hình thật (phương án của họ có hàng trăm nghìn
tam giác; đừng đặt mức chặn khiến file vô dụng). HIỂU (suy luận): áp cho mô hình/thao tác làm riêng; tool dùng lâu dài vẫn đưa vào Bộ Tool.

## ⛔ LÀM THEO ẢNH REF (Phúc, 17.12.2026, BẮT BUỘC)
Trước khi viết code theo ảnh ref: phóng to ảnh, lập bảng cho từng loại cấu kiện (số lượng, đặt ngang hay dọc, tiết diện, cách mỗi mép bao nhiêu, khoảng cách giữa các thanh, lớp trong/ngoài, chỗ bắt đầu/kết thúc, xử lý góc). Số ước lượng từ ảnh ghi là SUY LUẬN. Đủ quy trình: kho KienThucKienTruc `He-thong/quy-tac/lam-theo-ref.md`.

## ⛔ DỰNG HÌNH TỪ REF (Nho, 19.12.2026)
Thẳng ra thẳng, cong ra cong, vuông ra 90°: dựng viền thành chuỗi thẳng – cung (add_arc) – thẳng có điểm tiếp, không xấp xỉ bằng điểm nhiễu. Script tạo phương án mới thì tự xóa phương án cũ do chính nó tạo (gắn attribute nhãn, gỡ đúng nhóm có nhãn trong một bước undo, không đụng nhóm gốc). Đủ: kho KienThucKienTruc `He-thong/quy-tac/quy-tac-dung-hinh-sketchup.md`.

## Người dùng (phúc)
- Luôn trả lời bằng tiếng Việt có dấu đầy đủ. Hỏi vài câu ngắn để hiểu đúng trước khi làm.
- Không rành code: mỗi lần giao chỉ gửi MỘT file zip + hướng dẫn ngắn, từng bước.
- SketchUp 2022 trên Windows 11, làm kiến trúc (Phúc dặn 15.12.2026; trước ghi 2021). Vẫn viết Ruby 2.7.

## MỖI PHẦN MỀM MỘT KHO (người dùng yêu cầu 2026-11-26)
Người dùng hay chia sẻ bộ tool cho người khác, nên mỗi phần mềm có kho GitHub riêng:
- Photoshop: nhohoanglux-prog/BoToolPhotoshop (panel Tool Launcher, tool .jsx). KHÔNG đổi tên kho đó (panel cập nhật theo tên).
- SketchUp: kho này, nhohoanglux-prog/BoToolSketchUp (công khai).
- Phần mềm mới (InDesign, AutoCAD…) thì tạo kho mới BoTool<TênPhầnMềm>, có CLAUDE.md + CHANGELOG.md riêng.
Không để code SketchUp vào kho Photoshop và ngược lại.

Tool web (chạy trong trình duyệt, người dùng yêu cầu 2026-12-12) nằm ở `Web/<tên>/`, không vào `MaNguon/`; đọc README.md trong đó. Danh sách chung: kho KienThucKienTruc `Cong-cu/README.md`.

## Cấu trúc kho: MỘT bộ "Bộ Tool SketchUp" (người dùng yêu cầu 2026-11-26: giống bộ Photoshop, không đặt theo tên 1 tool)
```
MaNguon/                         = đúng cấu trúc thư mục Plugins của SketchUp (cũng là nội dung .rbz)
  phuc_botool.rb                 file nạp (register_extension "Bộ Tool SketchUp (Phúc)", version đọc từ launcher.rb)
  phuc_botool/launcher.rb        bảng tool + cập nhật; dòng @version/@date đầu file = phiên bản BỘ
  phuc_botool/launcher.html      giao diện bảng (tìm không dấu, nhóm thu gọn, nhãn MỚI, khung Có bản mới)
  phuc_botool/icons.js           icon Lucide (chép từ panel Photoshop, ISC, icons-LICENSE.txt), dùng TL_iconSvg
  phuc_botool/icon.svg           icon nút thanh công cụ
  phuc_botool/tools/<Id>/main.rb mỗi tool 1 thư mục; đầu file có @name @group @desc @version @date @icon @module
capnhat.json                     do dong_goi.py tạo: version/date/notes của bộ, tools[{id,name,version,date,notes}], files
BoToolSketchUp.rbz               do dong_goi.py tạo (cài lần đầu)
HuongDan.txt                     hướng dẫn cài (UTF-8 BOM, CRLF)
```
Bảng (module PhucBoTool): quét tools/*/main.rb, đọc header; bấm tool = `load` main.rb (khi mtime đổi) rồi gọi
`<@module>.show`. Menu Extensions > Bộ Tool SketchUp (Phúc) > Mở bảng tool + từng tool; toolbar "Bộ Tool SketchUp".
Cập nhật: sha qua api.github.com/repos/nhohoanglux-prog/BoToolSketchUp/commits/main (lỗi thì main/), đọc raw <sha>/capnhat.json,
so bộ + từng tool (tool mới chưa có cũng tính), tải HẾT file trong "files" từ raw <sha>/MaNguon/<f> rồi mới ghi vào
thư mục Plugins (File.dirname(ROOT)), lưu id tool vừa cập nhật vào Sketchup default PhucBoTool/new (nhãn MỚI, mất khi bấm chạy),
nạp lại launcher.rb + tải lại trang, tool nạp lại ở lần bấm sau → KHÔNG cần tắt SketchUp. Hằng số dùng `unless defined?`.
disable_old(): đổi tên Plugins/phuc_mat_bang_xien.rb (bản cài riêng v1.0–1.2) thành .rb.cu.
Mô phỏng kiểm thử: Ruby thường + mock Sketchup::Http/UI (không nằm trong kho). CHƯA chạy trên SketchUp thật.

## Tab Extensions (phuc_botool/kho_ngoai.rb, v1.9.0, 2026-12-13)
Người dùng muốn mang plugin tải ngoài giữa máy nhà và văn phòng (cả hai chiều), "quét hết, mình tick chọn", cất trên kho
GitHub RIÊNG TƯ, "kéo ra màn hình" bằng cả hai cách (thanh gốc + ghim Thanh Tool). Tab nhỏ, không chiếm chỗ tool của mình.
TUYỆT ĐỐI không đưa plugin bên thứ ba vào kho này (công khai). Plugin không đặt token: tool chỉ chép file vào thư mục
kho cục bộ, người dùng tự Push/Pull bằng GitHub Desktop. Không chép file khoá bản quyền; không xoá, không ghi đè plugin đã cài.
Thanh công cụ lấy bằng ObjectSpace (chỉ thấy thanh do Ruby tạo, không thấy thanh gốc của SketchUp). Đã thử bằng Ruby mock.
v1.9.1 (2026-12-13): người dùng cần thấy % và plugin nào đã xong; đồng bộ một chạm, trùng thì bỏ qua. Bản 1.9.0 cập nhật khi bảng đang mở thì tab kẹt "Đang đọc plugin" (thiếu callback): từ nay do_update đóng rồi mở lại bảng.
v1.9.2: người dùng không muốn tự chọn thư mục: find_repo dò bản clone PluginSketchUp; nút chọn tay vẫn giữ.

## Giao diện (v1.10.0, 2026-12-13)
Phúc: phải đẹp, sạch sẽ, trắng, tinh tế kiểu Apple. Khung chỉ đen/trắng/xám, không emoji; màu chỉ ở icon. Icon tool = khối trục đo có màu, nền trong suốt, vẽ bằng `python3 ve_icon.py` (tool mới thì thêm hình vào đó; thay quy ước ô màu bo góc cũ). Không dùng flex gap (CEF cũ). CHƯA chạy trên SketchUp thật.

## Thêm tool mới
**SketchUp 2021 chạy Ruby 2.7** (lỗi thật 2026-12-12, TamTron v1.0.0): không dùng cú pháp Ruby 3 như `def x(a) = ...`. `ruby -c` của Ruby 3 KHÔNG bắt được; kiểm bằng gem `parser` (`require 'parser/ruby27'`, Parser::Ruby27) trước khi đẩy.
1. Tạo MaNguon/phuc_botool/tools/<Id>/main.rb (+ dialog.html nếu cần), module riêng `PhucBoTool::<Id>` có `self.show`.
   Đầu file:
   ```
   # encoding: UTF-8
   # @name: Tên hiện trong bảng
   # @group: Nhóm (Diễn họa, Mô hình, Xuất file...)
   # @desc: Một dòng mô tả ngắn.
   # @version: 1.0.0
   # @date: 2026-11-26
   # @icon: layers          (tên icon Lucide có trong icons.js)
   # @module: PhucBoTool::<Id>
   ```
   Không đăng ký menu/extension riêng trong tool (bảng lo). Không dùng hằng số VERSION (đọc @version từ file).
   BẮT BUỘC vẽ icon riêng trong ve_icon.py (khối 3D có màu, nền trong suốt, đúng việc tool làm); dong_goi.py chặn nếu thiếu.
2. CHANGELOG.md thêm `- <Id> v1.0.0: ...` (thiếu thì dong_goi.py báo lỗi).

## Khi sửa tool / bảng
1. Sửa code. Tăng @version + @date của tool đó; sửa bảng thì tăng @version + @date đầu launcher.rb.
2. CHANGELOG.md thêm dòng vào đầu mục ngày: `- MatBangXien v1.4.0: ...` hoặc `- Bộ Tool SketchUp v1.1.0: ...`.
3. `python3 dong_goi.py` → capnhat.json, BoToolSketchUp.rbz, /mnt/project-files/BoToolSketchUp.zip (chưa có thư mục đó thì
   truyền thư mục ra khác). Làm trên nhánh riêng, mở pull request, tự gộp vào main (người dùng yêu cầu 2026-12-05).
4. Báo người dùng: mở bảng Bộ Tool là thấy "🔔 Có bản mới", bấm "⬇ Cập nhật ngay" (không cần tắt SketchUp).
   Chỉ gửi zip khi cài lần đầu hoặc khi đổi phuc_botool.rb (file nạp).
5. Tự cập nhật CLAUDE.md + CHANGELOG.md sau mỗi việc, không cần nhắc.

## BÁO TIẾN ĐỘ (người dùng yêu cầu 2026-11-26, BẮT BUỘC cho mọi tool chạy lâu)
Người dùng không biết tool có đang chạy không. Ruby chạy trên luồng chính nên hộp thoại không vẽ lại khi bận:
chia việc thành các bước, chạy bằng run_steps(title, [[tên bước, lambda]]) { chữ báo xong } (xem MatBangXien/main.rb):
mỗi bước trong UI.start_timer(0.05) riêng, trước bước gọi js progStep + Sketchup.status_text; bước trả false (stop_with)
= dừng có lý do; lỗi thì abort_operation nếu @op_open. Phía HTML chép khối CSS #prog + progStart/progStep/progDone/progFail
(khung dính đáy, thanh %, đồng hồ giây, vòng xoay CSS, khoá nút khi BUSY). Một lệnh nặng (add_group/copy, write_image)
không chia nhỏ được thì ghi rõ trong tên bước "có thể mất vài chục giây".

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

## Tool "Tường gạch cong" (tools/TuongGachCong, module PhucBoTool::TuongGachCong)
v1.0.0 (2026-12-05, bản demo): nhập số liệu tường thật, chia cho tỷ lệ (mặc định 1/3). Tỷ lệ nguyên: viên mini =
(viên thật - (n-1)·mạch cắt)/n (180×80×40, cắt 1 mm -> 59,3×26×12,7; 27 viên/viên thật); bề dày: số lớp = ceil, gọt
bề rộng cho khít (400 thật -> 5 lớp rộng 24). Viên chữ nhật đặt tiếp tuyến, góc tính ở mặt trong, so le, cắt ngắn ở
hai đầu cung. plan() là Ruby thuần; đã thử bằng Ruby + mock, CHƯA chạy trên SketchUp thật. Chờ phản hồi người dùng.
v1.1.0: người dùng yêu cầu gạch trước/sau so le -> mọi lớp chung góc chia theo lớp ngoài cùng, viên lớp trong gọt ngắn.
v1.2.0: ô bond ('3' mặc định,'5','1','0'=toàn ngang,'doc'). Hàng ngang: hn=ceil lớp theo bề dày (400 thật -> 3 đoạn 42,2), rộng theo cung = viên đủ rộng.
v1.3.0: build_selected: lấy cạnh đang chọn -> chains (ngắt ở ngã ba/góc >35°) -> path_plan (mm thật) dựng tại chỗ. Người dùng gửi ảnh: tường tròn lớn + 2 vách thẳng có cửa, muốn chọn khu vực rồi bấm tạo gạch. CHƯA xử lý: lanh tô trên cửa, khoá góc/giao tường.
HuongDan.txt (2026-12-05): hướng dẫn cài rút còn 5 bước, thêm mô tả Tường gạch cong.

## Cách người dùng gọi (2026-12-05)
"Bộ Tool SketchUp" = KHUNG (bảng: tìm không dấu, nhóm, mô tả, phiên bản/ngày, nút Cập nhật, cài 1 file .rbz) + các TOOL.
Khi liệt kê phải nói cả khung. "Diễn họa mặt cắt trắng đen" = Mặt bằng xiên. Gu thứ hai: vẽ tay (nền giấy, nét chì
mảnh phân cấp, xoay 45°, cắt đậm, người + cây, bút bi xanh).
MatBangXien v1.7.0: preset chi/butbi đặt rot 45, dir xd; ref đặt rot 0, dir xp.
CHƯA làm: nét run kiểu tay, vân giấy và hạt ngay trong SketchUp (đang dùng tool Photoshop HatAnh), tự thêm người/cây;
TuongGachCong chưa khoá góc, chưa xếp trên cửa.
XuatDAE v1.0.0: model.export với selectionset_only (khoá theo ruby.sketchup.com/file.exporter_options.html), CHƯA chạy thật.
DoiTyLe v1.0.0 (2026-12-05): người dùng muốn nhập cạnh a gốc + đo cạnh a hiện tại -> biết 1/? và scale vật (group/component) về 1/N. CHƯA chạy trên SketchUp thật. TuongGachCong v1.4.0 hiện tỷ lệ từng cạnh viên mini.
SoVoiNguoi v1.0.0 (2026-12-05): người dùng muốn so mô hình với người thật để lo mang vác, di chuyển; muốn nằm trong mục "Kiến thức kiến trúc", mục nhỏ "324 Praxis" -> đặt bằng @group "Kiến thức kiến trúc › 324 Praxis" (khung chưa có nhóm lồng nhau). Nguồn: Vinmec (chiều cao 2019-2020), HSE (25/16 kg); khối lượng riêng, cỡ cửa là giả định. CHƯA chạy trên SketchUp thật.
TuongGachCong v1.5.0 (2026-12-05): người dùng gửi ảnh lò gạch (giật cấp, vòm chân) + tường sau ghế (Flemish); chọn: tầng = mỗi dải một kiểu VÀ thụt cấp, preview hình trong tool, cả hai kiểu dựng. p['tiers']=[{h,bond,set}], p['arch']={on,w,h,sp}; slots() sinh khoảng 1 chiều rồi trừ ô vòm; preview()/path_preview() vẽ mặt ngoài khai triển trên canvas. Chưa chọn: màu gạch loang, gạch hở. Đã thử Ruby mock + Chromium, CHƯA chạy trên SketchUp thật.
TuongGachCong v1.6.0 (2026-12-05): ảnh sách Brick Studies; người dùng chọn thêm 3 kiểu hở, mục đích mô hình tường thu nhỏ, viên mini cắt từ 180×80×40. bond 'dan' (dày = dài viên), 'luoi' (dày = rộng viên), 'xoi' (viên ngang cách khe); p['gap'] mm thật; open? so le theo hàng để lỗ thông. Cấu tạo 'dan' là suy đoán từ ảnh. CHƯA chạy trên SketchUp thật.
TuongGachCong v1.7.0 (2026-12-05): ảnh người dùng khoanh đỏ = kiểu CHÍNH cần làm. bond 'ro': hàng chẵn viên dọc liền (mạch thẳng cột), hàng lẻ viên ngang tim đặt đúng mạch; dày = dài viên; p['wythes'] 2 (mặc định) hoặc 1. Số lớp dọc phía sau là SUY ĐOÁN, chờ người dùng xác nhận. CHƯA chạy trên SketchUp thật.
TuongGachCong v1.8.0 (2026-12-05): người dùng yêu cầu luôn ghi kích thước vữa và độ dài gạch. dims() -> bảng + hình chi tiết + bảng cắt trong dialog. Đổi pitch_h = cao mini + mạch (trước đó mạch ngang bị dày hơn số nhập do cộng cả hao mạch cắt). CHƯA chạy trên SketchUp thật.
SuaLoiCat v1.0.0 (2026-12-05): người dùng gửi ảnh trục đo bị cắt ngang nửa dưới. Chẩn đoán (suy luận) camera clipping; lùi eye dọc hướng nhìn, giữ height (song song) hoặc dolly fov (phối cảnh khi camera lọt trong mô hình). Nguồn: help.sketchup.com/en/sketchup/clipping-and-missing-faces, forums.sketchup.com/t/119465, /t/190865. CHƯA chạy trên SketchUp thật.
GiamLag v1.0.0 (2026-12-05): người dùng bị khựng sau 4-5 thao tác với mô hình khu trường; nguyên nhân CHƯA rõ (đã hỏi MB, Statistics, cấu hình, thao tác nào). Lưu trạng thái cũ vào attribute PhucGiamLag của model; không xoá, không purge. CHƯA chạy trên SketchUp thật.
HuongVan v1.0.0 (2026-12-05): người dùng gửi ảnh nền gỗ các mảng lệch vân. Dùng face.position_material 3 cặp điểm tính trong toạ độ thế giới, gốc chiếu từ gốc toạ độ. CHƯA chạy trên SketchUp thật.
HuongVan v1.1.0 (2026-12-05): NGƯỜI DÙNG ĐÃ CHẠY v1.0.0 trên SketchUp thật (áp dụng 16470 mặt, vân gỗ cùng hướng). Yêu cầu kéo theo hướng muốn -> DragTool. Phần kéo CHƯA chạy trên SketchUp thật.
DoVatLieu v1.0.0 (2026-12-05): người dùng muốn áp 1 vật liệu cho toàn bộ vật chọn/mô hình có nhiều group, component. Gán face.material (+back), instance.material; chia đợt 3000 mặt. CHƯA chạy trên SketchUp thật.
LỖI người dùng báo (2026-12-05): các phương án là bản copy, đổ vật liệu 1 cái đổi cả 4. Sửa: phuc_botool/tach_rieng.rb (chỉ make_unique definition còn dùng ngoài vùng chọn); DoVatLieu v1.1.0 mặc định bật, HuongVan v1.2.0 luôn tách. Tool đổi vật liệu mới phải dùng TachRieng. CHƯA chạy trên SketchUp thật.
DoVatLieu v1.2.0 (2026-12-05): người dùng thấy tìm tên vật liệu lâu -> Dropper (hút mặt đang nhìn, thừa hưởng vật liệu group). CHƯA chạy trên SketchUp thật.
DoVatLieu v1.3.0 (2026-12-05): thêm ô tìm vật liệu không dấu. Đã thử Chromium, CHƯA chạy trên SketchUp thật.
DoVatLieu v1.4.0 (2026-12-05): thêm vật liệu dùng gần đây (write_default base64, tối đa 8 hiện). CHƯA chạy trên SketchUp thật.
TuLuu v1.0.0 + khung v1.2.0 (2026-12-05): người dùng xin tự lưu 5 phút. Mặc định save_copy vào <tên>_TuLuu/, tuỳ chọn model.save; không xoá bản cũ; launcher.autostart bật lại khi mở SketchUp. CHƯA chạy trên SketchUp thật.
GhiChu v1.0.0 (2026-12-05): người dùng nhiều note trong các phương án, muốn tắt/bật/xoá từng cái. Dùng TachRieng với bộ lọc has_notes?; xoá phải xác nhận. CHƯA chạy trên SketchUp thật.
TuLuu v1.1.0 (2026-12-05): người dùng muốn mỗi lần lưu tên file có giờ và đè file cũ. Hiểu: một bản <tên>_MoiNhat_<giờ>.skp (đổi tên bản cũ rồi ghi đè), kích hoạt cả khi Ctrl+S; file gốc không đổi tên. Đã hỏi lại. CHƯA chạy trên SketchUp thật.
Scale2Diem v1.0.0 (2026-12-05): người dùng muốn scale ảnh (ảnh chụp có thước) bằng cách pick 2 điểm rồi nhập kích thước. Tool class Picker, chỉ scale vật được bấm (Image/Group/Component, hoặc vùng chọn chứa nó), phóng đều quanh điểm 1. Đã thử Ruby mock, CHƯA chạy trên SketchUp thật.
Khung v1.3.0 (2026-12-05): người dùng yêu cầu mỗi tool tự có icon đại diện -> tools/<Id>/icon.svg, launcher hiện bằng img data URI.
ChayFileRb v1.0.0 (2026-12-05): người dùng ngại mở Ruby Console + dán đường dẫn, muốn quăng file .rb vào tool là chạy. Kéo thả (FileReader, chép vào %APPDATA%/BoToolSketchUp/file_da_chay) + chọn file + chạy file mới nhất Downloads (hỏi xác nhận). Kéo thả trong HtmlDialog CHƯA kiểm chứng trên SketchUp thật.
SuaThanhGo v1.0.0 (2026-12-05): người dùng muốn sửa đúng 1 thanh trong bộ gỗ dựng từ sổ (script dung_thanh_go_v2.rb, group tên "A096 - 50x70x4900"). Scale khối tại góc, ẩn (không xoá) chữ/dim cũ, tạo mới. Đã thử Ruby mock, CHƯA chạy trên SketchUp thật.
Khung v1.4.0 (2026-12-05): người dùng thấy bảng chật, muốn bấm Sửa rồi xoá tool. Làm dạng ẩn (default PhucBoTool/hidden, id cách nhau dấu phẩy), cập nhật không làm hiện lại, có "Lấy lại". Quy ước mới: việc làm được bằng tool đang có thì chỉ cách dùng/thêm nút, tránh tạo tool thừa. Đã đề xuất gộp 3 tool kích thước, người dùng chưa chọn. Người dùng thêm: thùng rác giữ ~30 tool, quá thì "xoá luôn" -> làm: chuyển thư mục vào phuc_botool/_to_delete (giữ quy tắc không xoá), ghi default gone để cập nhật không tải lại. CHƯA chạy trên SketchUp thật.
DoVatLieu v1.5.0 (2026-12-07): người dùng thấy tên vật liệu (Material125...) không biết màu gì -> danh sách tự vẽ, mỗi dòng có ô màu (m.color, vật liệu có ảnh vân là màu trung bình, dấu ▦). Thêm Thư viện mẫu PRESETS (Thép, Phun sơn, Phun hạt màu, Màu; hex ước lượng bằng mắt từ ảnh mô hình, chỉ có màu, CHƯA có ảnh vân hạt): make_preset không ghi đè vật liệu đã có. Đã thử Ruby mock + kiểm cú pháp JS, CHƯA chạy trên SketchUp thật, CHƯA chụp được giao diện (Chromium treo). v1.6.0 ĐÃ LÀM: nhận diện hình người (tên nguoi/people/person/man/woman, hoặc component quay về camera cao 1,0–2,2 m = suy luận) rồi đổ màu riêng; collect() có tag :faces/:pfaces, person? kiểm tên trước rồi mới kiểm kích thước (cửa cao 2,1 m không bị nhầm trong mock). Đã thử Ruby mock, CHƯA chạy trên SketchUp thật; người dùng chưa xác nhận nhận diện đúng với người trong mô hình của họ.
DoVatLieu v1.7.0 (2026-12-07): người dùng chê ô xem trước chỉ là màu phẳng, muốn thấy map thật; ảnh v1.5.0–1.6.0 còn bị sọc chéo che màu (lỗi CSS, đã bỏ). Dùng Material#write_thumbnail(path, 96) (SketchUp 2018+) ghi vào MỘT file tạm Dir.tmpdir/PhucDoVatLieu_thumb.png (ghi đè, không xoá), đọc base64, gửi js thumbs() từng đợt 10, cache theo tên (nút Làm mới xoá cache). Đã thử Ruby mock; CHƯA chạy trên SketchUp thật (chưa chắc write_thumbnail cho ra ảnh có map đúng). Lỗi thì giữ ô màu trung bình.
DoVatLieu v1.8.0 (2026-12-07): người dùng gửi ảnh vân "đất nung đỏ (Terracotta / Red Clay)" muốn thêm làm vật liệu. PRESETS cho phép phần tử thứ 3 = tên file trong tools/DoVatLieu/map/<tên>.jpg (+ <tên>_s.jpg 96 px làm ảnh chip); make_preset gán mat.texture rồi texture.size = 0,8 m (lỗi thì giữ màu). Muốn thêm map khác: bỏ jpg 512 px + bản _s vào map/ và thêm dòng vào PRESETS. Đã thử Ruby mock, CHƯA chạy trên SketchUp thật (texture.size= chưa chắc có trong SketchUp 2021).
DoVatLieu v1.9.0 (2026-12-07): LỖI người dùng báo: bật nhận diện người, đổ xong cả file thành MỘT vật liệu khác (vì vật liệu chính vẫn đổ cho mọi thứ còn lại, đúng thiết kế nhưng không phải ý họ) và KHÔNG UNDO ĐƯỢC (nguyên nhân CHƯA rõ; nghi: guard gọi abort_operation khi không có thao tác mở, hoặc thao tác lớn chạy qua nhiều nhịp timer). Sửa: only_people (chỉ giữ pfaces/pobjects), abort_if_open với cờ @op_open, backup() = model.save_copy vào <tên>_TruocKhiDo/TruocKhiDo.skp trước mỗi lần đổ (ghi đè lần trước). Hỏi người dùng: lỗi cụ thể, Undo xám hay không làm gì, đã lưu chưa (chưa trả lời). CHƯA chạy trên SketchUp thật.
Khung v1.5.0 (2026-12-07): người dùng báo Ctrl+Z không hoàn tác được sau khi đổ vật liệu, yêu cầu thêm nút undo cho tất cả tool. Làm chung ở phuc_botool/nut_hoan_tac.rb (prepend UI::HtmlDialog: set_file mở file trong ROOT thì đăng ký callback phucUndo, show thì sau 0,7/1,5/3/6 giây execute_script chèn nút ↩ Hoàn tác + ↪ ở góc trên phải; Sketchup.undo / send_action editRedo:). Không sửa từng tool; bảng plugin khác không bị gắn. Nguyên nhân Ctrl+Z hỏng là SUY LUẬN (bảng đang focus nuốt phím). Nút có thể che góc trên phải của bảng. Đã thử Ruby mock, CHƯA chạy trên SketchUp thật; bảng đang mở trước khi cập nhật phải mở lại mới có nút.
BaoCaoVatLieu v1.0.0 (2026-12-07): người dùng bị đổ vật liệu đá nâu xám lên viền 5 phương án nền (ảnh 1 gốc: viền cam đất/trắng/trắng/trắng/cam đất/trắng theo vị trí, suy đoán), Ctrl+Z không ăn, file .skp/.skb đều đã dính; muốn đối chiếu bản gốc với bản lỗi -> tool chỉ đọc xuất txt/json (id mặt persistent_id, vật liệu mặt trước/sau, diện tích). Ý định tiếp: chế độ "Thay vật liệu cũ bằng mới" trong DoVatLieu và/hoặc khôi phục vật liệu theo persistent_id từ báo cáo bản gốc (CHƯA làm, chờ người dùng gửi 2 file báo cáo; entity make_unique sẽ có id mới nên chỉ khôi phục được phần đã tồn tại từ trước). Đã thử Ruby mock, CHƯA chạy trên SketchUp thật.
KhoiPhucVatLieu v1.0.0 (2026-12-07): từ 2 báo cáo người dùng gửi (gốc 12/1: 128693 mặt, lỗi 12/7: 122741 mặt): ở bản lỗi 93078 mặt đã thành Color_0002 '1' (gốc 433), mọi vật liệu khác biến mất (chỉ còn THẠCH CAO 13755, gỗ 13749, [Color C05] 2134 là do người dùng tự đổ). persistent_id KHÔNG khớp giữa 2 file (27/128k) nên không khôi phục theo id; khôi phục theo CHỮ KÝ HÌNH DẠNG nhóm (dãy diện tích mặt theo thứ tự): tính trên dữ liệu thật được 70343 mặt khôi phục, 21438 mặt không khớp (nhóm mới/đã sửa sau 12/1, ví dụ các bản sao phương án), 1297 mặt gốc cũng là đá. Chỉ sửa các mặt đang dùng vật liệu nhầm (mặc định Color_0002 '1'), giữ THẠCH CAO/gỗ người dùng đã đổ. Đã thử Ruby mock chạy trên 2 JSON thật (đá 93078 -> 22735), CHƯA chạy trên SketchUp thật. Nguyên nhân gốc: đổ vật liệu phạm vi CẢ MÔ HÌNH hoặc chọn rộng với vật liệu Color_0002 '1' (suy luận).
KhoiPhucVatLieu v1.1.0 (2026-12-07): người dùng báo chạy v1.0.0 ra 0/rất ít mặt, mô hình vẫn đá. Nguyên nhân CHƯA rõ; nghi (suy luận) chọn nhầm file báo cáo bản lỗi (cùng thư mục, tên na ná) vì mô phỏng trên 2 JSON thật ra 71.640 mặt khớp. Thêm chặn + hiện số liệu chẩn đoán. CHƯA chạy trên SketchUp thật; chờ ảnh hộp thoại.
DoVatLieu v1.10.0 (2026-12-07): người dùng xin thêm vật liệu kính mica. PRESETS phần tử thứ 4 = alpha; nhóm 'Kính / Mica' 10 mẫu, màu + alpha là ước lượng thông dụng của mình (không tra nguồn). Chưa có map ảnh. CHƯA chạy trên SketchUp thật (ô xem trước của vật liệu trong suốt chưa kiểm).
XuatDAE v1.1.0 (2026-12-07): người dùng báo 'SketchUp không xuất được file DAE' (ảnh, file có 4 chữ số ngày trong tên + tiếng Việt). Nguyên nhân CHƯA rõ; suy luận: tuỳ chọn export không hợp SketchUp 2021 hoặc đường dẫn có dấu. Thêm chuỗi thử 4 cách + báo cách dùng. CHƯA chạy trên SketchUp thật.
XuatDAE v1.1.1 + MatBangXien v1.7.1 (2026-12-07): người dùng thấy hộp thoại lỗi DAE hiện 2 lần. SUY LUẬN (lỗi SketchUp đã biết): UI.start_timer(repeat=false) có thể bị gọi lại khi trong callback mở UI.messagebox -> luôn `tid = UI.start_timer(..){ UI.stop_timer(tid); ... }` và khoá @busy khi callback có hộp thoại. Chưa sửa các tool khác (TuLuu, ChayFileRb, GiamLag, DoVatLieu) vì chưa thấy báo lặp. CHƯA chạy trên SketchUp thật.
DoiTyLe v1.1.0 (2026-12-07): người dùng muốn chọn vật rồi scale thẳng 1/150, không nhập cạnh. Thêm apply_quick (hệ số = from/n, from mặc định 1 = vật vẽ kích thước thật; HIỂU như vậy, chưa hỏi lại), neo ở góc min của vùng chọn, giữ bản gốc mặc định bật, chọn hình rời thì add_group. Lưu ô nhanh ở key 'quick'. Đã thử Ruby mock + node --check, CHƯA chạy trên SketchUp thật.
Khung v1.6.0 (2026-12-07): người dùng thấy phải tắt 2 cửa sổ (bảng + tool) sau mỗi lần dùng, hỏi có kéo tool ra vùng trắng (thanh công cụ) được không, chê vị trí nút Hoàn tác (che ô tìm). Làm: pin_ids (default PhucBoTool/pins), show_bar = HtmlDialog nhỏ bar.html chỉ icon tool đã ghim (UI::Toolbar KHÔNG thêm/bớt nút lúc đang chạy được nên dùng cửa sổ nhỏ; không dock được vào thanh của SketchUp), nhớ mở lại bằng default baropen; autohide mặc định bật, đóng bảng 0,3 s sau khi tool mở (bấm từ thanh nhỏ thì không đóng gì); nut_hoan_tac chuyển sang dải 26 px ở mép trên + paddingTop body, bỏ qua bar.html. CHƯA chạy trên SketchUp thật; cửa sổ tool vẫn do người dùng đóng (chưa tự đóng sau khi chạy xong).
LuuGiaoDien v1.0.0 (2026-12-07): người dùng muốn lưu template giao diện (chọn: vị trí thanh công cụ, khay Tray, phím tắt; mục đích: chép sang máy khác). SketchUp không có API Ruby cho bố cục toolbar: bố cục nằm trong đăng ký Windows HKCU\Software\SketchUp\SketchUp <năm> và chỉ ghi khi SketchUp đóng (nguồn: diễn đàn sketchucation/forums.sketchup.com; KHÔNG chép giữa các bản SketchUp khác nhau); thêm SharedPreferences.json/PrivatePreferences.json (SUY LUẬN theo diễn đàn, đường dẫn bản 2021 chưa kiểm). Tool: reg export -> lọc bỏ phần giấy phép/đăng nhập (EXCLUDE) và giá trị chứa đường dẫn user -> giaodien.reg + NapGiaoDien.bat (đợi đóng SketchUp, cất bản cũ vào _ban_cu_truoc_khi_nap rồi reg import). filter_reg thử bằng Ruby mock; reg export/import, bat CHƯA chạy trên Windows thật (máy người dùng không nối được lúc làm).

## KINH NGHIỆM RÚT RA (đọc trước khi sửa, người dùng yêu cầu lưu 2026-12-07)
- Đổ/đổi hàng loạt trên mô hình lớn: luôn có bản dự phòng (save_copy) trước, thao tác chia đợt, start_operation/commit, abort chỉ khi @op_open. Chưa bao giờ đổ vật liệu 'chính' cho mọi thứ khi chế độ chỉ-người (bài học DoVatLieu v1.9.0).
- Ctrl+Z có thể không ăn khi HtmlDialog giữ focus: có nút Hoàn tác dùng chung (nut_hoan_tac.rb), đặt ở dải mép trên, không đè lên nội dung.
- QUY TẮC (người dùng yêu cầu 2026-12-08: mọi tool chỉ báo MỘT lần): KHÔNG gọi UI.start_timer(giây, false) trực tiếp; dùng `PhucBoTool.once(giây) { }` (phuc_botool/mot_lan.rb, tool tự `load File.expand_path('../../mot_lan.rb', __dir__)`). Hẹn giờ không dừng sẽ chạy lại khi UI.messagebox đang mở (đã xảy ra thật với ChayFileRb: một file chạy rất nhiều lần).
- persistent_id KHÔNG giống nhau giữa các file: so khớp giữa 2 bản bằng chữ ký hình dạng (dãy diện tích mặt), không bằng id/tên (group không tên đổi tên).
- Báo cáo 2 bản (BaoCaoVatLieu) -> khôi phục (KhoiPhucVatLieu): người dùng hay chọn nhầm file bản lỗi, tool phải tự chặn và in số liệu chẩn đoán.
- model.export/save_copy với đường dẫn tiếng Việt có thể thất bại: thử nhiều cách + thư mục tạm tên không dấu.
- Không tạo tool thừa: việc làm được bằng tool có sẵn thì thêm nút/khung (vd DoiTyLe khung Nhanh). Mỗi lần giao: báo rõ CHƯA chạy trên SketchUp thật và đâu là suy luận.
- Bat/cmd: trong khối ( ) không để dấu ngoặc trong echo; dùng enabledelayedexpansion với !biến!.
- Không xoá file người dùng: chuyển vào _to_delete hoặc đổi tên thành _cu_<giờ>.
Khung v1.7.0 (2026-12-07): người dùng muốn 'bấm cập nhật thì cập nhật đồng thời cả SU lẫn trên GitHub', hỏi lại thì chọn 'Tự cập nhật, khỏi bấm' (đồng thời tick luôn 'gửi bộ giao diện + cài đặt tool lên GitHub'). Đã làm tự cập nhật (auto_update, @auto_done chống lặp, default PhucBoTool/autoupdate, do_update(true) không hộp thoại, ghi default autonote hiện khi mở bảng). CHƯA làm gửi ngược lên GitHub: cần token trong plugin (vi phạm quy tắc an toàn tài khoản) và kho CÔNG KHAI nên sẽ lộ cài đặt; đề xuất sao lưu qua thư mục OneDrive/Drive đồng bộ. Bản 1.6.0 trở về trước phải bấm cập nhật tay 1 lần để có tính năng này. CHƯA chạy trên SketchUp thật.
LuuGiaoDien v1.1.0–1.2.0 (2026-12-07): người dùng báo hộp chọn 'không thấy chữ gì' (ảnh: danh sách thả của UI.inputbox mất ký tự có dấu; nhãn và tiêu đề thì hiện được) -> KINH NGHIỆM: không dùng danh sách thả của UI.inputbox với tiếng Việt, dùng HtmlDialog (đã sửa; Scale2Diem dùng danh sách thả đơn vị ASCII nên ổn). Người dùng nói 'chủ yếu mình xuất cho bạn đọc tất cả' => mục đích chính là có file chữ gửi Claude đọc: thêm export_for_claude (một file DocBoiClaude_<giờ>.txt UTF-8: phiên bản, tool, extension, đăng ký lọc + rút gọn hex, 2 file json, thay %USERPROFILE%). Khi người dùng 'xuất' thiết lập/mô hình, ưu tiên file chữ đọc được, gửi vào chat. CHƯA chạy trên SketchUp thật.
Khung v1.7.1 + LuuGiaoDien v1.2.1 (2026-12-07): người dùng bảo 'nhớ thêm 1 chỗ các tool đã xoá'. HIỂU: chỗ xem tool đã xoá phải luôn thấy: thùng rác (hidden, tối đa 30) luôn hiện cuối bảng kể cả trống; file xuất cho Claude liệt kê hidden_ids + gone_ids. Chưa hỏi lại. CHƯA chạy trên SketchUp thật.

XuatDAE v1.2.0 + LuuGiaoDien v1.2.2 (2026-12-07): người dùng nói 'gửi claude là thuộc trong tool dae luôn, đừng cho chung với template'. HIỂU (suy luận, chưa hỏi lại): nút xuất file chữ cho Claude đọc (DocBoiClaude_<giờ>.txt) chuyển sang tool XuatDAE (hộp Có/Không khi bấm tool); LuuGiaoDien chỉ còn lưu/nạp template. XuatDAE nạp LuuGiaoDien/main.rb để dùng year/reg_key/read_reg/filter_reg/json_files/root_dir (nếu LuuGiaoDien đã loại hẳn thì phần này lỗi). CHƯA chạy trên SketchUp thật.

TinhGoTreo v1.0.0 (2026-12-07): người dùng gửi ảnh chat (gỗ gì, khung gì, treo như thế nào, tải trọng ra sao) và muốn tool tính gỗ, tải trọng, cách dàn từ kích thước khối đế, có ô nhập khổ tấm. Đã hỏi: tính CẢ dàn tấm và khung, đọc kích thước từ khối đang chọn, vật treo nặng bao nhiêu kg, kết quả đầy đủ (bảng chú thích + sơ đồ + dựng vào mô hình). tinh.js = hàm thuần (thử bằng node, tay kiểm σ khớp), dialog.html vẽ SVG, main.rb chỉ đo + dựng (mỗi tấm 1 group, pushpull ra ngoài, tối đa 600 tấm, start_operation + abort chỉ khi @op_open). Nguồn: khổ MDF 1220×2440/1830×2440, dày 3-25 mm, 680-840 kg/m³ (Trang Vàng VN); EN 338 C16/C24 (EngineeringToolbox, blueprints, Taylor Maxwell). GIẢ ĐỊNH của mình, chưa tra: ván ép 600 kg/m³, E C16 8000, fv C16 3,2, kmod 0,6, γM 1,3, võng L/300, thuật toán xếp tấm theo hàng đơn giản. Chưa xét mối nối/vít bám gỗ/ổn định. CHƯA chạy trên SketchUp thật (đã thử node + jsdom + Ruby mock kiểm toạ độ).
TinhGoTreo v1.1.0 (2026-12-07): người dùng gửi ảnh khối đế xoay nghiêng, số đo 3200×2333 là hộp bao theo trục mô hình (sai so với 2400×1200 thật). Đo theo inst.definition.bounds × xscale/yscale/zscale, nhớ khung = Transformation.axes(origin, trục chuẩn hoá); dựng tấm trong toạ độ riêng rồi wrap.transform!(frame). Chọn nhiều vật/hình rời vẫn hộp bao. Khối bị lật gương chưa xử lý. CHƯA chạy trên SketchUp thật (Ruby chỉ kiểm cú pháp, chưa mock hình học).
TinhGoTreo v2.0.0 (2026-12-07): người dùng gửi ảnh: số đo sai (hộp xanh khi chọn group là hộp bao có cả kích thước/chữ trong group; tool trước đó đo cả những thứ này) -> geo_add chỉ lấy Face/Edge/Image/instance lồng, bỏ Dimension/Text/Guide. Người dùng muốn thấy hình/3D cách sắp gỗ có thanh đỡ (vẽ tay: khung biên + thanh ngang), tool gọn đơn giản. Làm: Tinh.frame (2 thanh biên theo cạnh dài, thanh ngang theo cạnh ngắn cách tim ≤ sp, sát mặt trên TRONG khối: SUY LUẬN bố trí), hình isometric SVG (sắp xếp vẽ theo thứ tự xa-gần), kiểm tra thanh ngang như dầm gác 2 đầu (số dầm = số thanh ngang − 1). Nhịp/số dầm là giả định. Thử node+jsdom+ảnh SVG, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.1.0 (2026-12-07): người dùng dặn 'tính cả độ dày từng miếng gỗ ghép lại cho đúng thực tế'. HIỂU (suy luận, chưa hỏi lại): ghép giáp mí, quy tắc: trên/đáy và trước/sau phủ qua mép (cộng st mỗi bên có tấm kề), trái/phải nằm giữa, tấm nhô ra ngoài khối st. Tile có u,v (trong mặt, để vẽ sơ đồ) và gu,gv (toạ độ so với góc khối, để dựng và vẽ trục đo). Chưa tính độ dày thanh biên vào kích thước ngoài. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.2.0 (2026-12-07): người dùng 'điều chỉnh phần chống ngang dọc, highlight những thông số cần phải có'. HIỂU (suy luận, chưa hỏi lại): (a) chọn hướng thanh đỡ dir=auto|x|y|grid, Tinh.frame trả railsX/nRail/nCross/nLoad/span (grid: nhiều thanh dài sp2, thanh nối sp; chỉ kiểm thanh nối ngắn); (b) ô bắt buộc (N,L,W,H,khổ tấm,dày,thanh đỡ,khoảng cách tim,vật treo,số móc) viền cam + *, thiếu thì viền đỏ và chặn tính. Thử node (frame 4 hướng) + kiểm cú pháp JS, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.3.0 (2026-12-07): người dùng gửi ảnh kết quả và nói 'bạn đặt file kế bên, đổ vật liệu gỗ vào'. HIỂU (suy luận, chưa hỏi lại): cụm tấm/khung dựng ra KẾ BÊN khối đế (tịnh tiến dọc X riêng của khối, cách max(10% dài, 100 mm cỡ thật)) thay vì đè lên, và gán vật liệu màu gỗ (chưa có ảnh vân). Ô 'đặt kế bên khối đế' mặc định bật. Ruby kiểm cú pháp, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.3.1 (2026-12-07): người dùng gửi ảnh góc ghép sai ('bị sai'): bậc lệch + khe ở góc. Toạ độ tính trong plan() đúng (kiểm bằng số), nên nguyên nhân là SUY LUẬN: face.pushpull(±) đi ngược chiều với một số mặt. Đổi sang add_box (6 mặt, reverse! cho mặt hướng vào trong). CHƯA chạy trên SketchUp thật; chờ ảnh góc sau khi cập nhật.
TinhGoTreo v2.4.0 (2026-12-07): người dùng vẽ đỏ lên hình khung và nói 'cho tôi chỉnh con số thanh đỡ ngang luôn'. HIỂU (suy luận, chưa hỏi lại): ô nhập số thanh đỡ (nc, tính cả 2 đầu) và số thanh dài lưới (nr) thay cho khoảng cách tim. Thử node, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.5.0 (2026-12-07): người dùng gửi ảnh 'con ốc hay đinh gì đó, chi tiết kết nối như nào' và 'cho tôi tự điều chỉnh con số, bao nhiêu thanh ngang bao nhiêu thanh dọc'. HIỂU (suy luận, chưa hỏi lại): ngang = theo X (Dài), dọc = theo Y (Rộng); thanh ngang chạy suốt, thanh dọc nằm giữa (Tinh.frame nx/ny, railsX=true). Vít: Tinh.screws (4 loại mối, mm so với góc khối), main.rb add_screw trụ 8 cạnh. Nguồn quy tắc dài vít 2–3× dày tấm, 2/3 vào chi tiết nhận: Bob Vila, McFeely's; khoảng cách 150, đường kính 4, vị trí vít là GIẢ ĐỊNH. Chưa kiểm khả năng chịu nhổ. Thử node + mock Ruby (hướng mặt vít), CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.6.0 (2026-12-07): người dùng: 'làm xong phải cho ra số đo kích thước trên model gỗ để đối chiếu'. Dimension do add_dimension_linear trong group 'Số đo kiểm tra' (tối đa 60 tấm), bảng đối chiếu trong dialog. Ruby chỉ kiểm cú pháp, CHƯA chạy trên SketchUp thật. Người dùng gửi ảnh báo 'sai rồi' với tấm trên đo 1236 x 2436 cạnh khối 1200 x 2400 (đang hỏi lại ý: tấm trùm mép st mỗi bên theo quy tắc giáp mí v2.1.0, nên lớn hơn khối 36 mm và vượt bề rộng ván 1220).
TinhGoTreo v2.7.0 (2026-12-07): người dùng gửi ảnh: nhập cao 100 ra 118, xin ô nhập 'thụt vào bao nhiêu' để chèn foamex rồi đắp thạch cao. HIỂU (suy luận, chưa hỏi lại): tấm trên LỌT giữa 4 vách, mặt trên thụt rec mm dưới mép vách, cao tổng = số nhập; mặc định 'lọt, rec 0'; kiểu cũ (trùm) còn trong danh sách chọn. Tinh.plan topIn/rec, frame drop=rec+st, screws topIn/rec. Chưa tính tấm foamex/thạch cao thành chi tiết riêng (chỉ chừa hố). CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.7.1 (2026-12-07): người dùng khoanh ảnh 'nhìn nó tinh gọn'. Quy ước: dialog TinhGoTreo phải GỌN, mỗi ô một dòng ngắn, ghi chú dài để trong title/details, không thêm khối chữ dài.
TinhGoTreo v2.8.0 (2026-12-07): người dùng: 'không biết cần thêm bao nhiêu thanh để chịu lực cho chuẩn'. minBars() duyệt số thanh 2..80 bằng chính Tinh.frame + Tinh.beam, trả số ít nhất đạt (giữ hướng đang chọn; chế độ nhập số thì duyệt số thanh dọc). Chỉ kiểm thanh đỡ như dầm gác 2 đầu, giả định kmod 0,6, γM 1,3, hệ số tải 1,5; cần kỹ sư xác nhận nếu treo trên đầu người. Đã sửa nhầm lẫn v2.7.1 (xem CHANGELOG). CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.9.0 (2026-12-07): người dùng gửi ảnh 2400 vs 2436 ('kích thước bị sai'), 'cây đinh thiệt đâu, mọi thứ phải dựa trên tiêu chuẩn, cho biết số an toàn', 'ô thụt vô để các lớp thêm vào vừa chuẩn mô hình'. HIỂU: số nhập = kích thước NGOÀI (inner() trong dialog, shift/outerL gửi sang main.rb); lớp chèn foamex + thạch cao xếp từ mặt tấm trên lên trong hố thụt. Kiểm vít Tinh.screwRk (EN 1995-1-1: fh gỗ 0,082·ρk·d^-0,3 và fh tấm 65·d^-0,7·t^0,1 [nguồn structuralbasics.com], γM 1,3 bảng 2.3; My=0,3·fu·d^2,6, fax=20e-6·ρk², fu=400: NHỚ của mình, chưa đối chiếu gốc; chưa kiểm xuyên đầu vít, khoảng cách tối thiểu). BÀI HỌC: v2.8.0 làm mất chkHtml vì script thay đoạn giữa hai hàm; luôn chạy /tmp/jt.js (jsdom: calc + build) trước khi đẩy. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.9.1 (2026-12-07): người dùng gửi ảnh đầu vít lồi, bảo 'cho thụt vô ngang với mép gỗ, ko lồi ra'. add_screw: đầu vít đi từ mặt gỗ vào trong (chìm), mặt trên cao hơn mặt gỗ eps = 0,05 r (SUY LUẬN: tránh z-fighting). Đầu nằm trong hộp gỗ nên chỉ thấy đĩa phẳng. Không khoét lỗ vào tấm gỗ. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.10.0 (2026-12-07): người dùng xin 'hình ảnh các opts này trong tool' (4 phương án góc giao vẽ trong chat). Làm: khung #cpick 4 nút SVG isometric (cpDraw/cpSet/cpCur), chọn = đặt topm + run + rec (A over; B in,x; C in,y; D in,x,rec 14). Tinh.plan nhận p.run 'y' (tấm trái/phải a=W+eF+eB, trước/sau a=L) và Tinh.screws đổi mối cạnh đứng; state lưu key run (select ẩn). Người dùng cũng nhắn 'thêm hình thực tế vào nx ấy' (chưa rõ nx là gì, đã hỏi lại); môi trường không tải ảnh web về file được nên chưa có ảnh chụp thật. Thử node (plan x/y, screws) + jsdom bấm A–D; CHƯA chạy trên SketchUp thật (kiểu C chưa dựng thử).
TinhGoTreo v2.11.0 (2026-12-07): người dùng dặn 'các loại gỗ cũng nhớ cập nhật vô tool SU'. Danh sách MATS/WOODS trong dialog.html lấy từ Go/du-lieu-go.json của kho KienThucKienTruc (id, ro) + màu ước lượng; payload build có ct/ck (hex) cho vật liệu. QUY TẮC: khi thêm/sửa loại gỗ trong du-lieu-go.json thì cập nhật cả MATS/WOODS ở đây. Độ bền loại gỗ khung mới là GIẢ ĐỊNH C16. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.12.0 (2026-12-07): người dùng thấy tấm và khung khác vật liệu (màu) và xin 'các opts chọn vật liệu cho khung, bề mặt xung quanh, nút bấm chọn miếng nào nên có'. Làm: pill .tg cho f_* + bar_rail + bar_cross + lay_on; select tm/km + color tc/kc -> matCols() -> payload ct/ck; build lọc bars theo kind và bỏ vít 'khung' khi không dựng khung. Mặc định: tấm và khung theo loại (khác màu, đúng thực tế); 'Giống tấm' để cùng màu. Chưa chạy trên SketchUp thật; xem trước trong dialog vẫn dùng màu cố định.
TinhGoTreo v2.13.0 (2026-12-07): người dùng báo mất ô thụt/lớp chèn và hỏi 'lớp chèn các vật liệu khác phải cho nhập số liệu thụt bao nhiêu'. Nguyên nhân: recrow/layrow ẩn khi topm='over' (kiểu A mặc định). Sửa: luôn hiện + autoIn(); thêm l3n/l3 (lớp khác). QUY TẮC: không ẩn ô nhập theo chế độ khác, nếu cần thì tự chuyển chế độ. Người dùng hỏi 'đinh đâu': vít chỉ hiện ở chi tiết đang dựng; vách trước/sau/trái/phải đang tắt (nút viền trắng) nên chỉ thấy đinh ở mặt trên. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.14.0 (2026-12-07): người dùng khoanh ô thanh đỡ 50x100 và nói độ dày phải tương đương loại vật liệu, không thì thể hiện ghép nhiều tấm. HIỂU (suy luận, chưa hỏi lại): thanh đỡ làm từ tấm cắt dải dán nhiều lớp. bbEff()/bbN()/lamNote() trong dialog.html; build tách thanh thành n miếng (ln). CHƯA làm: ghép nhiều lớp cho tấm dày hơn khổ (vd 36 từ 18), lớp chèn từ tấm chuẩn. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.15.0 (2026-12-07): người dùng xin (a) bấm từng loại gỗ xem đặc tính ưu nhược trong tool -> WINFO + MATS/WOODS có id (sinh từ du-lieu-go.json; khi thêm loại gỗ phải cập nhật cả WINFO); (b) 'đơn giá từng linh kiện, kích thước, tổng, xuất pdf hoặc excel' -> buildQuote/renderQuote/exportQuote trong dialog.html, export_quote/xlsx_bytes/quote_html trong main.rb (zip stored tự viết, không gem). Giá khung ghép tính theo diện tích dải/diện tích tấm x giá tấm x (1+hao hụt 15% GIẢ ĐỊNH). Giá mặc định chỉ An Cường MDF/ván ép 18 mm; còn lại người dùng nhập. PDF = HTML mở trình duyệt rồi người dùng Lưu thành PDF (chưa có PDF trực tiếp). CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.15.1 (2026-12-07): thêm TỔNG TIỀN + TỔNG kg vào báo giá (q.kgs, q.kg). kg chưa gồm vít/foamex/thạch cao. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.15.2 (2026-12-07): người dùng thấy 'chưa đủ giá' khó hiểu, bảo tính giá vít hoặc chỉ ghi giá gỗ. Tìm giá vít TP.HCM (Chiaki, Trang Vàng) KHÔNG có giá nên không điền; q.opt/q.label đổi nhãn tổng. Muốn điền sẵn giá vít phải có nguồn giá thật. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.15.3 (2026-12-07): người dùng bảo kèm giá vít. Tìm được giá 1 kg vít gỗ đen (sieuthiocvit.com 65.000; kimkhihiepthao.vn 58.000; daisan.vn 57.750) và Chiaki: M4x35 ~594 con/kg. Giá tự ước = 60.000 x dài/(594x35) đ/con (VITKG, VITK35 trong dialog.html); số con/kg cỡ khác là SUY LUẬN. Giá không phải báo giá thật, cần gọi cửa hàng. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.16.0 (2026-12-07): người dùng xin bản vẽ kích thước từng cấu kiện để lắp. drawingHtml()/exportDrawing() trong dialog.html tạo HTML A3 ngang, Ruby open_drawing ghi file tạm rồi UI.openURL. Trình tự lắp là SUY LUẬN. CHƯA làm: DXF/DWG, mặt cắt mối góc. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.17.0 (2026-12-07): người dùng thấy sơ đồ cắt chỉ có mặt trên (các thanh khung không biết cắt từ đâu). Đã sửa: dải khung xếp chung với tấm ốp (p.extra), số tấm/tiền tấm gồm khung; khung gỗ nguyên có bảng chiều dài cưa. QUY TẮC: mọi chi tiết đưa vào báo giá/bản vẽ phải có chỗ trong sơ đồ cắt. Người dùng cũng gửi ảnh bản vẽ tủ quần áo mẫu (mặt đứng, mặt bằng, mặt cắt, chi tiết mối, khung tên, ghi chú) làm kiểu bản vẽ lắp mong muốn: CHƯA làm, chờ xác nhận. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.18.0 (2026-12-07): người dùng xin dàn phẳng từng cấu kiện thẳng hàng trên SU -> build_flat (xem CHANGELOG). Người dùng cũng hỏi 'không biết tool tính khối lượng, kích thước đúng không': đã tự đối chiếu bằng Python (khối 2400x1200x100, tấm 18, MDF 730: 45,52 kg, ngoài 2400x1200x100 khớp); khối lượng riêng, quy tắc ghép mép, công thức vít là giả định/nhớ. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.19.0 (2026-12-07): dàn phẳng xếp hàng song song canh trái (hàng ngang một dãy bị đè số đo); nút Xuất Excel kiểm tra trong tool (người dùng muốn tự kiểm số liệu, 'ngay trong tool luôn'); sửa lỗi khối lượng khung ghép dùng rhoK thay vì khối lượng riêng tấm. QUY TẮC: số liệu tool hiện phải đối chiếu được bằng Excel công thức; thêm tính toán mới thì thêm vào checkRows. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.20.0 (2026-12-07): bản vẽ lắp viết lại thành 2 tờ A3 trắng đen kiểu bản vẽ kiến trúc (người dùng gửi ảnh tủ quần áo mẫu): hình + bảng cấu kiện đánh số + khung tên. QUY TẮC: bản vẽ phải trắng đen, đánh số chú thích, không quá 2 tờ. Mọi hình vẽ bằng mm giấy (viewBox 0 0 420 297), tỷ lệ chọn tự động. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.20.1 (2026-12-07): QUY TẮC của người dùng: MỌI file xuất (báo giá PDF/Excel, bản vẽ) phải TRẮNG ĐEN, không nền màu. Thêm xuất mới thì dùng viền đen, nền trắng, in đậm để nhấn.
TinhGoTreo v2.21.0 (2026-12-07): thêm Bảng tính nhanh (qc*) nhập tay 3 số đo + KLR + đơn giá/m³, in trong bản vẽ. Người dùng báo máy vẫn ra bản vẽ cũ 4 tờ có màu (nghi cửa sổ tool mở từ trước khi cập nhật, SUY LUẬN), đã dặn đóng tool rồi mở lại.
TinhGoTreo v2.21.1 (2026-12-07): sửa lỗi mở tool bị mất lựa chọn (calc() ghi đè trạng thái đã lưu trước khi loadState). QUY TẮC: dialog nào lưu trạng thái phải có cờ LOADED, không save trước khi load; ô nhập mới phải thêm vào saveState.

## Tool "Khối đặc để in 3D" (tools/KhoiIn3D, module PhucBoTool::KhoiIn3D)
v1.0.0 (2026-12-08): người dùng in sa bàn quy hoạch 1/1000, Bambu Lab A1, đầu phun 0,4. Yêu cầu: bên trong các tầng đặc (in rỗng
bằng infill), bên ngoài giữ viền/gờ/ban công nhô, mỏng hơn 1 mm thì làm dày, vụn thì bỏ, mái giữ nguyên, khe giữa hai hàng trong
dãy dính liền, mỗi dãy một khối. core.rb = Ruby thuần (voxel 0,2 mm, mỗi hàng X là 1 số nguyên): align -> voxelize -> solidify
(bịt khe, loang ngoài trời, lấp khe theo Y ở 30–70% bề sâu, làm dày) -> triangles (lưới kín) -> STL nhị phân. Các ngưỡng là SUY LUẬN.
Hạn chế: bậc ô 0,2 mm trên mặt nghiêng; lỗ trống rộng hơn ô "Bịt lỗ" thì bên trong không đặc; phần làm dày có thể phình ra 0,4 mm.
Thử Ruby + mock, CHƯA chạy trên SketchUp thật (face.mesh, savepanel).
v1.1.0 (2026-12-08): người dùng muốn thấy trong SketchUp ("show" = SU, SUY LUẬN) và cắt thử trước, xuất STL sau. build_preview (add_faces_from_mesh, group nâng lên trên dãy gốc), cut (section plane trong group), save_stl dùng lưới đã tính. Chiều giữ/bỏ của mặt cắt CHƯA kiểm chứng (có nút Đảo phía).

XuatDAE v1.3.0 (2026-12-08): người dùng báo đã có file .dae nhưng thanh trạng thái vẫn 'Đang xuất DAE', SketchUp đứng, phải tắt app. Nguyên nhân CHƯA xác định; suy luận: (a) model.export trả false dù đã ghi file nên tool xuất lại tới 4 lần, (b) hộp 'Đã xuất' bị khuất, (c) model.export không trả về. Sửa (a), (b); với (c) đọc %TEMP%\PhucXuatDAE\nhatky.txt (dòng 'bắt đầu' không có 'xong'). CHƯA chạy trên SketchUp thật.

Khung v1.8.0 (2026-12-09): người dùng muốn tool đã ghim nằm trên đầu bảng. Nhóm '📌 Đã ghim' (PINGRP trong launcher.html) đứng đầu, thứ tự theo pinAt; tool ghim không lặp lại ở nhóm cũ (HIỂU như vậy, chưa hỏi lại). Thử node, CHƯA chạy trên SketchUp thật.

CayMoHinh v1.0.0 (2026-12-09): người dùng gửi ảnh sa bàn (đĩa xanh mỏng chồng lớp, cành khô cong) và xin tool tạo/thay cây. Màu, dáng cành, tỷ lệ cành khô 35% là ƯỚC LƯỢNG từ ảnh. Cây là component PhucCay_<kiểu>_<0..2> dựng cỡ 1000 mm rồi thu nhỏ; tag 'Cây mô hình'; cây cũ hidden + attribute PhucCay/an. CHƯA chạy trên SketchUp thật.
CayMoHinh v1.1.0 (2026-12-09): người dùng: 'phải tính cả tán cây không đâm vô cành khác, đúng tỷ lệ, thực tế làm y chang được'. Vùng chiếm chỗ = đường tròn trên mặt bằng, không cho chồng (kể cả khác cao độ); không vừa thì hạ cỡ, vẫn không vừa thì bỏ (giữ cây cũ). Tán thật 6 m, cao 7 m, thân 0,8 mm, khe 0,5 mm là GIẢ ĐỊNH. CHƯA xét va chạm với nhà/công trình.
CayMoHinh v1.2.0 (2026-12-09): người dùng muốn màu xậm đậm, hơi trắng, cây trắng luôn cho các phương án. TONG trong main.rb (mã màu là ƯỚC LƯỢNG). Mỗi tông là definition riêng nên nhiều phương án khác tông cùng tồn tại; doi_mau dùng TachRieng. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.22.0 (2026-12-09): người dùng gửi ảnh khoanh 'xốp' (bên ngoài) và 'gỗ' (bên trong), nói 'gỗ bên trong, xốp bọc bên ngoài, và final tách lớp ra', 'độ dày xốp các cạnh hông tự chọn tự chỉnh'. Ba câu hỏi thêm không được trả lời nên HIỂU (suy luận): xốp chỉ bọc 4 cạnh hông (không đáy, không mặt trên); xốp nằm trong số nhập ngoài (inner() trừ fo_*; woodOuter() cho Ruby biết hộp gỗ); tách lớp = bản thứ 2 đặt bên cạnh (build lặp 2 lần, ex_gap mặc định 100 mm: xốp ra 2×, vách ra 1×, lớp chèn nâng (i+1)×, khung ở giữa, bản này không vít và số đo). CHƯA làm: móc treo, giá/khối lượng xốp trong báo giá. Thử Ruby mock + jsdom, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.23.0 (2026-12-09): người dùng gửi file .dae 318 MB khung dựng tay, bảo chỉnh tool theo đó và 'để 2 cục này để mốt gắn móc treo'. ĐO TỪ FILE (Python lxml, bỏ độ nghiêng 3 mm/450 mm của file): ngoài 1400 x 450,7; xốp vách 3 mm (cao 91), xốp mặt trên 6 mm phủ cả mép; gỗ vách 9 mm cao 82, tấm gỗ mặt trên 9 mm (gỗ ngoài 3..1397 x 3..447,7 x cao 91, tổng 97); 2 vách dọc + 4 vách ngang (cách tim 461,7, gồm 2 đầu), không đáy; vật liệu 'gỗ' (ván ép sồi) và OldLace (xốp). Thêm fo_t (xốp trên), hk_on/hk_s, presetTay(). Vị trí 2 cục móc (2 góc trong đầu trái, cao từ đáy tới dưới tấm trên, cạnh 40) là SUY LUẬN từ ảnh khoanh. Chưa đọc vật liệu chung tool gán (chỉ dùng tên vật liệu). Thử jsdom + Ruby mock, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.24.0 (2026-12-09): người dùng gửi ảnh + file .dae 'xuất trình bày tách lớp' (khối group_2358). ĐO TỪ FILE: gỗ mặt trên nâng 597 mm, xốp mặt trên nâng 923 mm so với vị trí lắp (cao khung 97); vách, xốp vách, 2 cục móc dang ra ngang trên mặt bằng; khối lắp xong đặt bên cạnh. Thêm ex_tw (600) và ex_tf (925), chỉ áp cho mặt trên; khoảng dang ngang vẫn theo ex_gap. Màu xốp mặt trên (228,221,206) là ƯỚC LƯỢNG. Thử Ruby mock, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.25.0 (2026-12-09): người dùng gửi ảnh cắt mô hình tổng thành 3 mảnh ghép lại (khoanh đỏ miếng xốp thừa bên phải mảnh trái): cạnh ghép không có xốp hoàn thiện. HIỂU (suy luận): chỉ bỏ xốp ở cạnh ghép (vách gỗ vẫn giữ); xốp mặt trên vẫn phủ phần còn lại. mg_l/mg_r/mg_f/mg_b làm foamV() trả 0 cho cạnh đó. Thử jsdom (3 mảnh), CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.26.0 (2026-12-09): người dùng gửi ảnh hình xem trước cũ (khung + tấm trong suốt) và ảnh tách lớp SketchUp: 'preview như này đâu, pick cái nào thì chỉ hiện cái đó'. isoSvg vẽ 6 lớp (ISOL), isoSel chọn lớp, isoPick(k,ev). Vách gỗ trong hình xem trước vẽ đơn giản (full cạnh), thanh đỡ trong vẫn là khung đỡ cũ của tool (thanh nằm ngang, khác vách ván ép đứng 9 mm bạn dựng tay: CHƯA đổi). Đã vẽ thử ra ảnh bằng jsdom + rsvg, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.27.0 (2026-12-09): người dùng gửi 2 ảnh khoanh đỏ: (a) hướng treo của tôi nên cục vuông phải đúng (3 mảnh bản đồ, mỗi mảnh 2 vệt đỏ ở CẠNH TRÊN) -> hk_e chọn cạnh, mặc định 'sau' (HIỂU: trên bản đồ = +Y, suy luận); (b) 'tách thanh gỗ thì cái nào đẩy ra xóa vị trí cũ' -> HIỂU (suy luận): thanh biên/thanh sát vách của tool trùng vị trí vách ván nên còn sót trong bản tách; thêm bar_wall (Tinh.frame p.walls: chỉ vách ngăn giữa, cách đều tim với 2 vách đầu: vách i ở x = -bw + i*(L+bw)/(c+1)). Số 452,7 và 914,3 mm khớp file .dae dựng tay. CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.28.0 (2026-12-09): người dùng gửi ảnh so bản tool (trên) với bản 'Sửa' (dưới) + file xuất_sửa.dae, bảo 'cập nhật lại tool'. ĐO TỪ FILE (bản sửa): bỏ 2 thanh biên và 2 thanh đầu, giữ 3 thanh đỡ giữa (u 350,8 / 692,5 / 1034,2 so với mép tấm trên, tức 341,8 / 683,5 / 1025,2 từ mép trong; dài 411 = rộng trong trừ 2x9, tức cách vách 9 mm mỗi bên: GIỮ ĐÚNG NHƯ BẠN SỬA, hỏi lại nếu muốn chạm vách); cục móc 25 x 25 x 25 mm, cách vách 9 mm, đỉnh cách tấm trên 5 mm (cao 55..80 so với đáy vách 85), ở 2 góc đầu +Y. Tinh.frame p.walls đổi công thức về step=(lg-bw)/(c+1), x=i*step. Ô hk_g (cách vách). Số vách giữa 3 = ny 5 (tính cả 2 vách đầu). CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.29.0 (2026-12-09): người dùng khoanh đầu vách dài ghi '100': 'tự điều chỉnh khống chế miếng gỗ này cao nhất định, vd 100, cho dễ cắt, số chẵn'. HIỂU (suy luận, chưa hỏi lại): đó là chiều cao VÁCH gỗ; ô wh, syncWall() ghi đè ô H = wh + tấm trên + xốp trên (+đáy). Vách 100 -> tổng 115 (100+9+6). Thử jsdom, CHƯA chạy trên SketchUp thật.
TinhGoTreo v2.30.0 (2026-12-09): người dùng gửi ảnh bản tách lớp có khung hộp (thanh biên + thanh đầu) ở giữa VÀ 4 vách đã đẩy ra, gạch X lên 4 vách đẩy ra: 'nếu vậy tách ra ko có mấy cạnh này'. HIỂU (suy luận): vách và thanh biên trùng nhau, không được có cả hai. Làm: wallsEff() = có vách nào bật hoặc người dùng tự bật; Tinh.frame p.walls bỏ thanh biên/thanh đầu; wallUser lưu lựa chọn tay (state key bar_wall). Nếu người dùng thật ra muốn BỎ vách đẩy ra và giữ khung hộp thì làm ngược lại (chưa hỏi). CHƯA chạy trên SketchUp thật.
TamTron v1.0.0 (2026-12-12): người dùng xin tool xác định tâm đường tròn. HIỂU (suy luận): đánh dấu tâm của đường tròn đang chọn để bắt điểm. Tính tâm từ các đỉnh (không dùng ArcCurve#center), lệch quá 0,5% bán kính thì coi là không tròn; hình chữ nhật/đa giác đều cũng ra tâm. Thử Ruby + mock, CHƯA chạy trên SketchUp thật.
TamTron v1.0.2 (2026-12-12): người dùng chạy thật, mặt tròn bị hai đường cắt ngang báo "không tìm được". SUY LUẬN: đỉnh chỗ cắt nằm giữa đoạn, lệch quá 0,5%. Thêm circle_most (đồng thuận, ≥8 đỉnh và ≥60%). Thử trên viền mặt thật trong DAE của họ + mô phỏng bị cắt; CHƯA xác nhận trên SketchUp thật.
DucLoTuong v1.0.0 (2026-12-12): người dùng gửi 2 ảnh (lỗ cửa trên tường cong; mặt chữ nhật đặt trước tường trắng) và xin tool đục lỗ. HIỂU (suy luận từ ảnh, không hỏi): chọn mặt vẽ -> intersect_with với "dao" hình lăng trụ, bỏ mảnh trong lỗ, dựng má; chỉ đục phía tường gần mặt vẽ (các lớp cách nhau ≤1 m), tách riêng component trước khi đục, ẩn (không xoá) hình vẽ. intersect_with mới mô phỏng giả, CHƯA chạy trên SketchUp thật.
TamTron v1.0.3 (2026-12-12): người dùng muốn tâm khối tường tròn; bản 1.0.2 trượt với vành 2 vòng nối nhau (thử Ruby), thêm ring(). CHƯA chạy trên SketchUp thật.
TamTron v1.0.4 (2026-12-12): người dùng chạy thật trên đĩa 1388 cạnh báo không tìm được (SUY LUẬN: nét bên trong làm sai). Thêm outer(): bao lồi + đường tròn phải ôm trọn mọi điểm. CHƯA xác nhận trên SketchUp thật.
ThepI v1.0.0 (2026-12-12): người dùng gửi ảnh giàn vì kèo, xin thay mỗi thanh bằng thép I 400×200 (xám trắng), rồi gửi DAE. Giàn thật: dải phẳng rộng 400 vuông góc mặt giàn (dài 84 m, cao 4,5 m, ô 4 m), KHÔNG có bề dày trong mặt giàn -> bản .rb đầu ghép nhầm hai cánh thành 1 thanh. Sửa: flat?(mặt) -> mỗi đường là một trục; frame() lấy N = hướng mỏng nhất; H tự nằm ngang giàn khi giàn cũ rộng ≈ H (SUY LUẬN). Đã thử trên hình thật trích từ DAE (45 thanh), CHƯA chạy trên SketchUp thật.
KhoiDongLai v1.0.0 (2026-12-13): người dùng hay phải tắt SketchUp rồi tự tìm mở lại file. PowerShell -EncodedCommand chờ PID tắt rồi mở lại; SketchUp chỉ quit khi PowerShell đã ghi file cờ. CHƯA chạy trên SketchUp/Windows thật.
TatThanhCongCu v1.0.0 + khung v1.13.0 (2026-12-13): [Phúc] mới cài SU 2022, plugin bật quá nhiều thanh, muốn một nút tắt lẹ. Toggle ẩn/hiện mọi UI::Toolbar Ruby (trừ Bộ Tool). CHƯA chạy trên SketchUp thật.
TatThanhCongCu v1.1.0 + khung v1.14.0 (2026-12-13): [Phúc] 'thêm cái tắt nút lâu dài vô tool'. HIỂU: tắt thì lần mở SketchUp sau vẫn tắt. CHƯA chạy trên SketchUp thật.
MauThanhCongCu v1.0.0 + khung v1.15.0 (2026-12-13): [Phúc] tick thanh plugin muốn hiện, lưu/cập nhật template, sang máy khác bấm là ra. Template là JSON tên thanh trong <kho PluginSketchUp>/mau_thanh_cong_cu (chưa có kho: AppData), có xuất/nạp file. Thanh đã bỏ tick bị ẩn lại mỗi lần mở SketchUp. CHƯA chạy trên SketchUp thật.
[Phúc] 2026-12-13: tool ít dùng thì KHÔNG đặt nút ra thanh ngoài, chỉ để trong bảng Bộ Tool (khung v1.15.1).
[Phúc] 2026-12-13 (khung v1.16.0): template thanh công cụ phải nằm TRONG tab Extensions, không làm tool riêng. MauThanhCongCu chỉ còn là mã nền, ẩn khỏi bảng.
[Phúc] 2026-12-13: cập nhật thành công thì KHÔNG bật hộp thông báo (khung v1.16.1).
[Phúc] 2026-12-13 (v1.16.2): mở file khác trong SU 2022 thanh plugin hiện lại. Nguyên nhân CHƯA xác nhận (suy luận: plugin tự .show, hoặc chưa bấm tool tắt). Thêm AppObserver + áp lại 1/4/12/30 s. CHƯA chạy trên SketchUp thật.
LỖI ĐÃ MẮC (v1.16.0–1.16.2): ẩn tool khỏi `tools` làm `diff` tưởng là tool mới, báo cập nhật mãi. Muốn ẩn tool: chỉ lọc ở `tools`, `diff` dùng `all_tools`; trước khi giao thử diff(capnhat.json) phải rỗng.
TatThanhCongCu v1.1.2: SU 2022 vẫn sót thanh (ClothWorks, Vertex Tools...). SUY LUẬN visible? trả sai nên hide tất cả. CHƯA xác nhận trên máy thật; còn sót thì xin danh sách từ Ruby Console.
[Phúc] 2026-12-13: cuối bảng phải hiện GIỜ cập nhật (v1.16.5; dong_goi.py tự ghi giờ VN vào @date khi phiên bản bộ đổi).
DanChay v1.0.0 (2026-12-13): [Phúc] muốn bấm một cái là code vào Ruby Console, càng nhanh càng tốt. Đọc clipboard (PowerShell), chạy, chép kết quả (clip). Hỏi trước nếu code có lệnh xoá/đụng file. CHƯA chạy trên SketchUp/Windows thật.
Đồng bộ template (bộ v1.18.0, 2026-12-13): [Phúc] muốn lưu xong bấm một nút là lên GitHub. tools/MauThanhCongCu/dong_bo.rb gọi git chính thức (Git for Windows hoặc git kèm GitHub Desktop), đăng nhập qua Git Credential Manager; KHÔNG nhúng token vào tool, không force push, chỉ đẩy thư mục mau_thanh_cong_cu vào kho RIÊNG TƯ. Thay ghi chú v1.7.0 'CHƯA làm gửi ngược lên GitHub'. Đã thử bằng Ruby + git thật với kho giả trên Linux, CHƯA chạy trên Windows/SketchUp thật.

OngKinh v1.0.0 (2026-12-14): [Phúc] muốn trong SU chỉnh được tiêu cự/góc nhìn như bảng Camera của D5. Tiêu cự quy theo bề ngang 36 mm (suy đoán khớp D5, chờ Phúc so). CHƯA chạy trên SketchUp thật.

## [Phúc 2026-12-14] KHÔNG BẮT PHÚC TẢI FILE
Mỗi script .rb làm riêng cho Phúc: thêm file `LenhMoi/<ten_khong_dau>.rb` và chèn một mục vào ĐẦU `LenhMoi/danh_sach.json` ({file, ten, ngay}), giữ tối đa 6 mục (mục cũ rời danh sách), đẩy lên main; Phúc bấm tool "Chạy lệnh mới của Claude" rồi bấm Chạy (không cần cập nhật bộ). Script phải chạy lại được sau khi hoàn tác. Kho CÔNG KHAI: không đưa dữ liệu riêng vào script. Vẫn viết Ruby 2.7, chạy ruby -c.

## 🔴 CHỌN MODEL (Phúc, 26.12.2026, thay bản 14.12)
- **Chỉ dùng Sonnet** (kể cả khi mở luồng mới hay giao việc cho subagent). Không dùng Opus, Haiku hay model khác.
- Ngoại lệ duy nhất: chính Phúc tự chọn hoặc yêu cầu model khác.
- AI không tự đổi được model của đoạn chat: chat đang chạy model khác mà Phúc không chọn thì nhắc 1 dòng để đổi.

DungBoiCanh v1.0.0 (2026-12-14): đúc từ việc dựng map UIA Yongding. Online: Overpass (nhà, đường, nước, cỏ) + SRTM30m (opentopodata, 100 điểm/lượt), lọc trung vị 5x5, ô "đất bằng"; lưu JSON vào Documents/BoiCanh và dựng lại được từ file (thêm nhà thiếu vào "elements"). Offline: Delaunay từ đường/điểm chọn hoặc CSV. core.rb là Ruby thuần. Đã thử SketchUp mock với OSM + cao độ thật (TP.HCM; OSM lấy từ api.openstreetmap.org đổi sang dạng out geom, Overpass chưa gọi thật), CHƯA chạy trên SketchUp thật. Chưa làm: ảnh vệ tinh, mái nhà, cầu, lỗ trong khối nhà. Quy trình: kho KienThucKienTruc Cong-cu/Dung-boi-canh-dia-hinh/.

PavilionYongding v1.0.0 (2026-12-17): [Phúc] gom nguyên bộ tool làm Yongding vào một nút. mai.rb chép từ "Phuc Tools – Mái gập UIA" v4.1 (kho PluginSketchUp, bản gốc không đổi), module đổi thành PhucBoTool::PavilionYongding::Mai, giữ DICT/tag cũ; chieu_net.rb từ chieu-net-len-dia-hinh.rb. KHÔNG đưa vào các lệnh dựng lại bản đồ của yongding-cap-nhat.rb (phụ thuộc file trên máy, có xoá mô hình bối cảnh cũ). Đã thử Ruby mock, CHƯA chạy trên SketchUp thật.

DayTreo v1.0.0 (2026-12-17): [Phúc] cần móc dây treo, chọn line ra cáp căng. Hiểu (suy luận): móc ở cả hai đầu. Dùng hàm của PavilionYongding/mai.rb; dựng ở cỡ 100x rồi thu lại. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.0.0 (2026-12-17): [Phúc] muốn tool chỉ vẽ trên mặt phẳng đã chọn, tránh vẽ sang mặt khác. Điểm = InputPoint nếu nằm trên mặt, không thì tia nhìn cắt mặt phẳng; mặt phải ở ngữ cảnh đang mở. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.1.0 (2026-12-17): [Phúc] vẽ nét trên mặt mà mặt không chia, muốn quét hết là nét dời lên mặt; gộp vào tool này (không tạo tool mới). SUY LUẬN nguyên nhân: nét lệch khỏi mặt phẳng. Hỏi thẳng góc / theo hướng nhìn; nét cũ ẩn; đầu nét cách mép < 5 mm thì dính mép. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.2.0 (2026-12-17): [Phúc] đã chạy 1.1.0 thật, chọn Có mà mặt không chia (ảnh: nhiều mặt chồng, nét xuyên mặt). Lỗi: 1.1.0 chỉ lấy nét rời và không cắt nét đã có mặt. Nay gom mọi nét, cắt hết chỗ giao, dựng trong group mới, ẩn hình cũ. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.3.0 (2026-12-17): [Phúc] gửi .dae tấm thật (42 x 27 m): mặt chồng nhau, đỉnh cách cạnh 8-32 mm. Nâng ngưỡng dính 5 -> 50 mm, thêm weld. Muốn thử lại: lấy cạnh tam giác từ DAE chạy snap/cut/weld. CHƯA chạy trên SketchUp thật.

VeTrenMat v1.4.0 (2026-12-17): [Phúc] chạy thật, sau khi chia bị mất mặt (ảnh). SUY LUẬN find_faces bỏ sót; đổi sang loops() tự dò ô kín rồi add_face. CHƯA chạy trên SketchUp thật.

NetNhat v1.0.0 (2026-12-17): [Phúc] muốn kiểu x-ray về nét (mảnh, mờ, màu nhạt) nhưng mặt đặc, có nút bóng đổ. Dùng Monochrome (RenderMode 5) + FaceFrontColor nên không sửa vật liệu; đổi lại mất vân gỗ. EdgeColorMode 1 = nét một màu (theo trí nhớ, chưa kiểm). CHƯA chạy trên SketchUp thật.

KhungGan v1.0.0 (2026-12-17): [Phúc] khung gân gỗ như ván khuôn (ảnh), bấm/chọn mặt tường; cây chống kéo từng đường đến khi Esc. Đã hỏi: như ảnh, 50x100 cách 600, chọn nhiều mặt hoặc từng mặt, dải xanh trong ảnh chỉ minh hoạ. Cấu tạo thanh ngang áp mặt + thanh đứng ngoài là SUY LUẬN từ ảnh. Chỉ mặt đứng. CHƯA chạy trên SketchUp thật.

KhungGan v1.1.0 (2026-12-17): [Phúc] bản 1.0.0 làm không đúng ảnh (đếm và đo ẩu). Đo lại: thanh ngang đặt nằm ở 0/11/60/100% chiều cao từ đỉnh; thanh đứng ngoài thanh ngang, dừng ở thanh thứ hai, không đứng sát góc gấp. Bản lề tam giác ở góc lõm trong ảnh CHƯA làm. CHƯA chạy trên SketchUp thật.

KhungGan v1.2.0 (2026-12-17): LỖI [Phúc] báo: ô trống + "undefined", khung mất thanh ngang, do DEF khai báo `unless defined?` nên cập nhật nóng giữ bản cũ. Mặc định phải là HÀM, không phải hằng số. Khi làm theo ref: TỰ dựng thử ra ảnh và so với ref trước khi giao.

KhungGan v1.3.0 (2026-12-17): [Phúc] khoanh đáy ảnh: còn sót khe cách sàn (ước 4% chiều cao tường). Thông số đo từ ref phải hiện trong tool và sửa được. Nâng group chứa tường (nhớ attribute lifted). CHƯA chạy trên SketchUp thật.

KhungGan v1.3.1 (2026-12-17): LỖI [Phúc] báo: bản 1.3.0 tự nâng cả tường công trình. TUYỆT ĐỐI không di chuyển/sửa hình của Phúc khi chỉ được nhờ chỉnh khung; khe cách sàn chỉ áp cho thanh ngang dưới. Thanh giữa (chữ "giữa") cách đều thanh trên và dưới.

DayTreo v1.1.0 (2026-12-17): [Phúc] chọn trần trước rồi bấm điểm trên vật, dây thẳng đứng lên trần. Không chọn nét = chế độ trần. Trần che vật nên dò điểm bằng raytest xuyên trần. Chỉ thêm dây, không sửa hình. CHƯA chạy trên SketchUp thật.

DayTreo v1.2.0 (2026-12-17): [Phúc] chọn trần xong trần tự ẩn, bấm xong hiện lại. Cả phiên treo là 1 bước Ctrl+Z (thao tác transparent). CHƯA chạy trên SketchUp thật.

DayTreo v1.2.1 (2026-12-17): [Phúc] bấm trần mà trần không ẩn, không ra dây. SUY LUẬN: trần dày, chỉ ẩn 1 mặt. Nay ẩn cả tấm (group/khối liền mỏng dẹt). CHƯA xác nhận trên SketchUp thật.

Từ khoá tìm tool (2026-12-17): [Phúc] hay quên tên tool. Đầu main.rb có thể thêm dòng @keywords (từ gợi nhớ, cách nhau dấu phẩy), ô tìm đọc cả dòng này. Tool mới nên có.

LenhMoi chong_chuyen_dan.rb (2026-12-17): [Phúc] bị chê cây chống không có nguyên tắc, chọn hướng "chuyển dần". Bấm mặt ngoài thanh đứng, cùng góc, điểm tì nâng đều; vật đang chọn (chống cũ) bị ẩn, không xoá. CHƯA chạy trên SketchUp thật.

chong_chuyen_dan.rb bản 2: [Phúc] chân chống phải ăn theo đế hoặc đế chỉnh theo. Hai chế độ; không sửa đế cũ. CHƯA chạy trên SketchUp thật.

chong_chuyen_dan.rb bản 3: LỖI [Phúc] báo: hứa đặt kế bên mà dựng tại chỗ. Phương án mới LUÔN đặt kế bên bản gốc. CHƯA chạy trên SketchUp thật.

chong_chuyen_dan.rb bản 4: [Phúc] gửi ảnh khung chống tam giác + bao cát, muốn chống theo kiểu đó và thấp dần. Mặc định tì 85% -> 40%. CHƯA chạy trên SketchUp thật.

chong_tu_dong.rb (2026-12-17): [Phúc] không muốn bấm từng thanh, muốn chạy là có phương án kế bên. Tự nhận khối hộp "Go khung". CHƯA chạy trên SketchUp thật.

chong_tu_dong.rb bản 2: LỖI [Phúc] báo bản chép thiếu nhiều. SUY LUẬN: lọc theo vùng quá hẹp và nhận tấm là chống cũ. Chép phương án = chép mọi thứ đang hiện, không đoán.

chong_va.rb (2026-12-17): [Phúc] chiều cao thấp dần theo đường cong vẽ tay, chân đặt ngoài rìa đế cách 200, không thêm lại cây đã xoá. Vá trên nhóm Phuong an chong có sẵn; mép đế dò bằng raytest. Chiều "ngoài" là hiểu theo lời Phúc, số âm = vào trong. CHƯA chạy trên SketchUp thật.

chong_moi.rb (2026-12-17): LỖI [Phúc] báo: chong_va "không thấy nhóm". SUY LUẬN: đang mở trong nhóm cây chống. Script LenhMoi phải close_active hết rồi tìm đệ quy, không giả định đang ở ngoài cùng. CHƯA chạy trên SketchUp thật.

chong_chu_a.rb (2026-12-17): [Phúc] "anh" yêu cầu các phương án chống cùng một ngôn ngữ; ref khung A chân kép + ghế (triển lãm) và khung tam giác bao cát. HIỂU (suy luận): gộp cả hai, mọi thanh đứng một kiểu, không thấp dần; đế tính sau (không sửa). Tỷ lệ đo từ ảnh là ước lượng, sửa được trong hộp số. CHƯA chạy trên SketchUp thật.

chong_chu_a.rb bản 2: [Phúc] "bịch cát xếp lộn xộn, bỏ bàn ăn đi" (bàn ăn = mặt ghế trắng, HIỂU). Mẫu bao: definition Component_35 + vật liệu zparty40. CHƯA chạy trên SketchUp thật.

bo_chong_thay_bao.rb (2026-12-17): [Phúc] có chỗ không cần chống; bao tự vẽ trông như bình vì file "-cho-claude.txt" chỉ có chữ, không có hình khối. Script nạp .skp bằng definitions.load, không đẩy mô hình bên thứ ba lên kho. CHƯA chạy trên SketchUp thật.

Thay bao (2026-12-17): LỖI thật: file 3D Warehouse nạp được nhưng lọc theo vật liệu gán ở instance không ra bao nào. Bản "-cho-claude.txt" không cho biết vật liệu gán ở khối hay ở mặt: đừng suy từ đó. Duyệt đệ quy khối đáy trong file vừa nạp.

ChayFileRb v1.3.0 (2026-12-18): [Phúc] muốn thấy chạy tới đâu (%) và nút dọn file .rb/.dae ở Tải Về/Download (không đụng Plugins). File .rb chạy lâu của Claude phải chia bước bằng `PhucBoTool::ChayFileRb.buoc(tên, [[bước, lambda]]) { chữ }` (dự phòng nếu không có: chạy thẳng). CHƯA chạy trên SketchUp thật.

CatMoHinh v1.0.0 (2026-12-17): [Phúc] gửi ảnh khối chung cư có đường cam (một đường chính trái→giữa→phải-dưới + nhánh từ trên xuống, kiểu chữ T) và muốn "tool cắt" chia thành 3 phần để in 3D. HIỂU (suy luận từ ảnh, chưa hỏi lại): cắt THẲNG ĐỨNG theo đường vẽ trên mặt bằng, đường có thể gấp khúc; hai đầu đường tự kéo dài ra hết khối. Cách làm: bản sao phẳng (explode hết group lồng) đặt gốc toạ độ; mỗi đường cắt = `intersect_with` với "dao" (group các mặt đứng, cùng cách DucLoTuong), rồi nhân đôi và xoá mặt phía bên kia (mặt ở phía nào xét bằng điểm trong mặt). Nhánh chỉ cắt phần chứa nó => PHẢI vẽ đường chính trước. `plan.rb` là Ruby thuần (đã thử: 3 phần; vẽ ngược thứ tự thành 4). Không có khớp ghép, mặt cắt mô hình hở chưa bịt (tuỳ chọn "Bịt kín" dùng `find_faces`, chưa thử). CHƯA chạy trên SketchUp thật; chưa thử với khối hàng trăm nghìn tam giác (có thể chậm).

GoChu v1.0.0 (2026-12-19): [Phúc] muốn tool gõ text theo font tự chọn (ví dụ Montserrat, LHanoienne), bấm tạo rồi kéo scale trên màn hình. HIỂU (suy luận, chưa hỏi lại): chữ 3D một group; Tool Placer hai bước (đặt, rồi kéo chuột scale với đầu phải chữ bám chuột, gõ số = cao chữ mm); lưu thiết lập ở Sketchup default PhucBoTool/GoChu. Font không có thì SketchUp lặng lẽ dùng font khác (không dò được). Chữ một dòng. Bộ v1.37.0. CHƯA chạy trên SketchUp thật.

GoChu v1.1.0 (2026-12-19): [Phúc] báo thiếu font LHanoienne trong ô Font. Nguyên nhân (suy luận): datalist chỉ hiện mục khớp chữ đang gõ. Kho nào cũng không có file font LHanoienne. Nay đọc font cài trong Windows bằng PowerShell, hiện hộp chọn + báo đã cài/chưa cài. Muốn dùng LHanoienne: Phúc cài file font vào Windows (nếu muốn tool tự nạp thì phải gửi file font, chưa có). Bộ v1.37.1. CHƯA chạy trên SketchUp thật.

GoChu v1.2.0 (2026-12-19): [Phúc] 'chỉ thể hiện 3 font timenew, arial, monsreat, lhnoi' (kể 4 tên, HIỂU hiện cả 4): Times New Roman, Arial, Montserrat, LHanoienne; bỏ danh sách mọi font. Font chưa cài ghi (CHƯA cài). Bộ v1.37.2. CHƯA chạy trên SketchUp thật.

Font LHanoienne (2026-12-19): [Phúc] đã cài trên laptop; file .otf lưu ở kho RIÊNG TƯ KienThucKienTruc `324-Praxis/Font/` (bản quyền Manh Nguyen, KHÔNG đưa vào kho công khai này). Máy khác phải cài tay thì GoChu mới thấy font (ô font ghi "CHƯA cài" nếu thiếu).

KhungGan v1.4.0 (2026-12-19): [Phúc] muốn khung cũ + khung mới (dày, ref) đều có trong tool khung. Mục "Khung chống chữ A" (ChongTool, chong_frame, kiểu 'cu'/'day', khoá c_*). LenhMoi/khung_day.rb đổi cả block sang kiểu dày, đồng đều (bản chép kế bên, tự xoá bản cũ, thuộc tính PhucKhungDay). Số đo kiểu dày là suy luận từ ảnh ref. CHƯA chạy trên SketchUp thật.

KhungGan v1.4.1 (2026-12-19): [Phúc] chê kiểu Dày khác ref. Đo lại: chân vươn ~35%, đỉnh 96%, 3 thanh chống ngắn giữa bề rộng chân (17/41/65%), 2 thanh chéo chữ K, thanh nối mảnh. Suy luận từ ảnh. CHƯA chạy trên SketchUp thật.

KhungGan v1.5.0 (2026-12-19): [Phúc] chốt 'hệ khung chuẩn' (file riêng, thư mục chat 'Vẽ khung gỗ bằng RB') thay các khung trong block đỏ. Kiểu 'chuan' trong chong_frame + LenhMoi/khung_chuan.rb; kích thước từ báo cáo -cho-claude.txt, tỉ lệ theo cao cột. CHƯA chạy trên SketchUp thật.

khung_chuan.rb bản 2 (2026-12-19): [Phúc] 'tạo nguyên phương án mới kế bên': script chép CẢ đế + block (mọi vật đang chọn), không chỉ khung. Phương án mới LUÔN nguyên bộ, đặt kế bên không đè. CHƯA chạy trên SketchUp thật.

## [Phúc 2026-12-19] SCRIPT KHÔNG BẮT CHỌN ĐỐI TƯỢNG
Script LenhMoi tuyệt đối không dùng vùng chọn (model.selection) làm điều kiện hay đầu vào: tự tìm trong toàn model (nhóm cấp ngoài đang hiện, theo hệ chống/tên/vị trí), tự tạo bản mới đặt kế bên không đè, tự xoá bản cũ do chính nó tạo (attribute nhãn). Chọn nhầm hay không chọn không được làm script hỏng. Đã sửa khung_chuan, khung_day, chu_a_day_du, dung_8_de_vang.

bao_cat_len_khung.rb bản 2 (2026-12-19): [Phúc] 'chọn vật thể sai, xếp trong Component_49.skp' (file riêng của Phúc, KHÔNG đưa vào kho công khai): script ưu tiên Component#49 (tìm trong model hoặc nạp file từ Tải về/Desktop/Documents), bao cát nhận theo vật liệu sandbag/_21, chân xiên theo hình học. Cấu trúc thật của Component_49 CHƯA biết (không đọc được model.dat), nhận diện là SUY LUẬN. CHƯA chạy trên SketchUp thật.
bao_cat_len_khung.rb (2026-12-19, bản đầu): [Phúc] đặt bao cát lên các khung chuẩn như ref (khoanh đỏ một phương án có nền cam, file 261217 - Model Study - nho.daedfz.dae). Tên group trong .dae bị mất nên không biết phương án nào; script làm cho mọi phương án có 'He chong chuan'. Chân xiên = thanh cao nhất trong khung; hướng ra ngoài = từ đỉnh về chân. CHƯA chạy trên SketchUp thật.

## ⛔🔴 [Phúc 2026-12-19, 'lần cuối cùng', CỰC KỲ QUAN TRỌNG] SCRIPT CHẠY ĐỘC LẬP
Mỗi script .rb phải chạy một mình: KHÔNG bắt chọn đối tượng, KHÔNG bắt chạy script khác trước. Thiếu thành phần thì tự dựng trong cùng lần chạy (một bước undo). Cách chạy trong bảng rườm rà thì xuất sẵn MỘT file .rb hoàn chỉnh tên rõ nghĩa để Phúc thả vào luôn (vẫn đăng ký trong LenhMoi/danh_sach.json). Trước khi giao grep `selection` và 'chạy ... trước'. Ví dụ: LenhMoi/phuong_an_moi_khung_chuan_bao_cat.rb (khung chuẩn + bao cát một lần). Đủ: kho KienThucKienTruc quy-tac-dung-hinh-sketchup.md mục 5.

GiaoCatNangCao v1.0.0 (2026-12-19): [Phúc] tool giao cắt nâng cao, không cần solid, phải phân biệt rõ A/B. Chọn trong tool (Picker, không dùng model.selection); A xanh dương, B cam, vẽ lại cạnh + khung nét đứt trong khung nhìn. core.rb = Ruby thuần (đoạn giao tam giác-tam giác, trong/ngoài bằng tia thẳng đứng 3 lệch bỏ phiếu 2/3 theo từng vỏ liền mặt; đã thử bằng Ruby). Áp dụng: chép phẳng A, B (add_instance + explode) vào group làm việc, Entities#intersect_with giữa hai group (SUY LUẬN: nhận mảng entities của group khác; có dự phòng truyền Entities), phân loại mặt rồi erase_entities. Mặt nằm đúng trên mặt kia (cùng phẳng) bị bỏ qua. Vật liệu gán ở group (không ở mặt) mất khi chép phẳng. Kết quả gắn attribute PhucGiaoCat/ketqua, lần sau tự thay. CHƯA chạy trên SketchUp thật: intersect_with giữa hai group, add_instance(group.definition), draw_text (cần SU 2022; có kiểm respond_to?).

GiaoCatNangCao v1.1.0 (2026-12-19): [Phúc] 'nguyên cái group này đâm thủng 2 cái tường'. Kiểu 'pierce' (mặc định): B đâm thủng nhiều A; classify() nhận mảnh "trong" khi tia chẵn lẻ nói trong HOẶC mọi cạnh của mảnh đều là cạnh giao (đỉnh trùng đỉnh của vật kia, ô băm 0,004 in): lỗ đâm thủng nhận được dù B hở. Luôn native_cut hai chiều. Khe hở = nở B theo 3 trục (SUY LUẬN, xấp xỉ với thanh xiên). Ảnh Phúc gửi cho thấy group được tô xanh dương = đang là A (bị cắt) chứ không phải B: SUY LUẬN nguyên nhân không ra lỗ. CHƯA chạy trên SketchUp thật.

GiaoCatNangCao v1.2.0 (2026-12-19): [Phúc] muốn phần cắt rộng hơn khoảng 5 ly: khe hở mặc định 5 mm (khoá 'khe'). offset_clear dời đỉnh B theo pháp tuyến miter (Entities#transform_by_vectors, CHƯA chạy trên SketchUp thật); chiều ngoài theo tia chẵn lẻ, B hở thì giữ chiều pháp tuyến (suy luận).

GiaoCatNangCao v1.3.0 (2026-12-19): [Phúc] kèm ảnh nút Intersect của Solid Tools: 'chỉ cần tạo cái lỗ, cái vần giao, còn lại hai vật giữ nguyên'. Kiểu mới 'hole' (mặc định, khoá lưu mode13): apply_hole sửa A tại chỗ, không chép kế bên; B chép tạm (gbm, nở khe) rồi xoá; hole_in đệ quy vào group/component lồng (make_unique component dùng chung), intersect_with một chiều rồi bỏ mặt A trong B qua drop_faces_only (chỉ xoá cạnh vừa mất mặt, không đụng đường có sẵn của A). A là mặt rời thì báo lỗi (SUY LUẬN, chưa làm). CHƯA chạy trên SketchUp thật (chưa mock được intersect_with); Parser::Ruby27 và node --check đạt.

GiaoCatNangCao v1.3.1 (2026-12-19): [Phúc] 'thấy thêm cái gì hết trơn, cái kia đâu?': kiểu Đường giao + 'ẩn A và B gốc' làm vật biến mất. Nay Đường giao tại chỗ, không ẩn, @prev giữ nét đỏ, báo số đoạn. QUY TẮC: mọi tool phải báo kết quả rõ (số lượng, hoặc lý do không có gì: chỉ chạm/không chồng). CHƯA chạy trên SketchUp thật.

GiaoCatNangCao v1.3.3 (2026-12-19): LỖI [Phúc] báo 'chọn thẻ Khoét lỗ không được': hằng số MODES `unless defined?` giữ bản cũ sau cập nhật nóng. QUY TẮC: danh sách kiểu/tiêu đề phải là HÀM, không phải hằng số (lặp lại bài KhungGan v1.2.0). Luôn mở với kiểu mặc định chọn sẵn, nút chính cố định ở đáy hộp thoại.

NhinThang v1.0.0 (2026-12-21): [Phúc] 'chọn mặt phẳng thì màn hình nhìn thẳng góc với mặt đó trong SU'. Picker bấm mặt -> camera.set nhìn vuông góc, giữ khoảng cách + kiểu chiếu, up = Z chiếu vào mặt. Không sửa mô hình. CHƯA chạy trên SketchUp thật (transformation_at cho mặt trong group chưa kiểm).

Khung v1.40.0 (2026-12-21): [Phúc] gửi ảnh khoanh đỏ thanh công cụ SketchUp, muốn tool ghim nằm ra đó. sync_pin_toolbar trong launcher.rb: UI::Toolbar thật 'Tool đã ghim (Bộ Tool)', mỗi tool ghim một UI::Command (icon.svg của tool, validation proc xám khi bỏ ghim). Bớt nút chỉ có hiệu lực khi mở lại SketchUp (suy luận); thêm nút lúc chạy là thử. CHƯA chạy trên SketchUp thật.

GoChu v1.3.0 (2026-12-21): [Phúc] 'font chữ đặt lên mặt phẳng xiên' (ảnh hộp thoại Gõ chữ). Ô onface (mặc định bật): Placer lấy mặt từ InputPoint#face, khung = Transformation.axes(x ngang trên mặt, y dốc theo mặt, z pháp tuyến hướng người xem). Bộ v1.41.0. CHƯA chạy trên SketchUp thật.

⛔ [Phúc 2026-12-21] TƯỜNG VẬT THỂ CỦA CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG (chỉnh là đổi cả mô hình): tool chỉ đọc, chữ chú thích đặt trong group riêng bên ngoài, trước/sau phải so số mặt/cạnh/diện tích/vị trí. Mẫu: LenhMoi/dien_tich_tuong.rb (diện tích từng tường, xuất bảng dán Google Sheet 'Bảng dự toán - Nhà máy 324').

## ⛔🔴 [Phúc 2026-12-21] CHỈ GIAO FILE .rb TẢI ĐƯỢC (THAY quy tắc 'không bắt tải file' ngày 14.12)
Phúc: 'tôi kêu bạn gửi file rb tôi paste vô chứ đâu có kêu bạn vô Chạy lệnh mới, từ giờ chỉ nhớ tải file rb'. Mọi script SketchUp làm riêng: LUÔN lưu file .rb vào /mnt/project-files/sketchup/ và đính kèm trong tin nhắn để Phúc tải/thả; KHÔNG bảo Phúc dùng bảng 'Chạy lệnh mới của Claude'. Vẫn có thể giữ bản trong LenhMoi/ để lưu trữ, nhưng không coi đó là cách giao.

dien_tich_tuong.rb v3 (2026-12-21): LỖI [Phúc] báo v2 quét cả nhà máy/cây và dùng chữ 2D. QUY TẮC: chú thích 'tường' chỉ áp cho đúng loại vật Phúc nêu (tấm trong suốt có chữ tên), KHÔNG có cách dự phòng quét hết; chú thích diện tích = chữ 3D (add_3d_text) dưới chữ tên, không dùng Text 2D/Dimension rải khắp. Luôn kèm file xoá chú thích. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4 (2026-12-21): tên tấm = Phúc đặt (thuộc tính mô hình) > tên group > nhận dạng chữ 3D (đoán, chưa hiệu chỉnh) > ?k; tấm cùng diện tích+độ dày ghép cặp. Không ghi attribute vào tường. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4.1 (2026-12-21): LỖI [Phúc] báo: đặt tên phóng tới kính bình thường (0.00 m2). Tấm không đo được/< 0,3 m2 bị loại trước khi hỏi; luôn chọn tô sáng tấm đang hỏi. CHƯA chạy trên SketchUp thật.

dien_tich_tuong.rb v4.2 (2026-12-21): [Phúc] 'tự kiểm lại': B2 ra 18,23 thay vì 10,02 (chênh = 8,21 = một tấm khác, SUY LUẬN: group chứa tấm rời). Đo theo khối rời (khoi_roi), chỉ lấy khối lớn nhất; sửa hướng chữ khi chữ tên lật gương. QUY TẮC: mọi số đo diện tích phải đối chiếu số Phúc tự đo trên ảnh (B1 12,96 khớp). CHƯA chạy trên SketchUp thật.

## [Phúc 25.12.2026] Spec-kit
Tool mới, tính năng nhiều bước, lỗi sửa mãi chưa xong: viết đặc tả trước theo kho KienThucKienTruc `He-thong/skills/spec-kit/SKILL.md`. Việc nhỏ thì không dùng. Kho này công khai: đặc tả không ghi thông tin riêng.

DanGiay v1.0.0 (30.12.2026): [Phúc] "bấm 3 điểm để biết mặt, chọn mặt phẳng đặt lên, đặt lên mặt phẳng giấy chung". Đặc tả: dac-ta/dan-giay.md. Tờ giấy trong SU to bằng giấy thật x tỷ lệ; PDF tự ghi (không cần máy in của SketchUp). Mảnh đọc theo hình thật nên Move trong tờ vẫn đúng. Không dùng model.selection, không sửa hình gốc. CHƯA chạy trên SketchUp thật.

DanGiay v1.1.0 (30.12.2026): [Phúc] "chỉ cần dùng kích thước thật đang có và dàn lên mp mới tạo". Kiểu mặc định = thật (1:1, đặt lên mặt bấm vào, nhóm type=real); kiểu giấy giữ làm tuỳ chọn. Tool trong Bộ Tool chỉ giao qua GitHub, không gửi .rb. Bản 1.0.0 Phúc đã mở được bảng trên SketchUp thật.

## Cầu nối Claude (MCP gọn) – tools/CauNoiMCP + MCP/ (2026-12-30)
[Nho] muốn MCP tốn ít token hơn .rb: tự làm, chỉ 2 công cụ (`ruby` có save_as, `lenh`), server 127.0.0.1:9877 + token mới mỗi lần bật, lệnh lưu ở %APPDATA%/BoToolSketchUp/mcp/lenh (bản cũ vào _to_delete). Giữ mô tả công cụ NGẮN, không thêm công cụ nếu `ruby`/lệnh lưu làm được. Đổi MCP/claude-desktop thì tăng version trong manifest.json + index.mjs rồi đóng lại .mcpb. Đã thử: MCP SDK client + SketchUp giả lập; CHƯA chạy trên SketchUp/Claude Desktop thật. Đặc tả: dac-ta/cau-noi-mcp.md.

DanGiay v1.2.0 (30.12.2026): [Phúc] "dịch chuyển nguyên cái miếng gỗ cho nó nằm lên mp, có tên thấy hay". Miếng = nhóm trong cùng chứa mặt (nếu ra dáng ván), không thì phần dính liền với mặt; tách riêng nhóm cha dùng chung trước khi xoá. Không gọi add_group(entities) ngoài active context (dễ sập). Tên: [Phúc] "đặt tên do mình tự chọn, để bảng chữ cái, tạo được cái nào thì nhảy số" -> nút A-Z + ô gõ, đếm riêng từng chữ. Chưa thử trên SketchUp thật phần dời.

DauMaiTuong v1.0.0 (30.12.2026): [Nho] "cạnh mái chạm vô cạnh tường thì có dấu trên tường" để làm mô hình đúng cao độ, vị trí. HIỂU (suy luận): mặt dốc 1–75° (≥1 m²) gặp mặt đứng (cao ≥300, rộng ≥400 mm), khe mặc định 30 mm; dấu là nhóm riêng có nhãn PhucDauMai, chạy lại tự thay; không sửa hình gốc, không dùng selection. Cao độ = Z so với gốc trục. CHƯA chạy trên SketchUp thật.

DauMaiTuong v1.1.0 (30.12.2026): [Nho] "kiểu tôi muốn chiếu qua mặt 1 bên tường á". Mặc định: bấm mặt tường -> chiếu vuông góc các cạnh mái quay về tường lên mặt đó (không cần chạm; bỏ ram sát sàn, chỉ lớp mái gần nhất +1 m); bấm lại cùng mặt thì thay dấu mặt đó. Enter = cách tự tìm chỗ chạm cũ. HIỂU là chiếu ngang (suy luận). CHƯA chạy trên SketchUp thật.

KichThuocMai v1.0.0 (30.12.2026): [Nho] muốn nút ghi kích thước định vị cho các phương án mái, copy ra kế bên, mỗi mái một màu trong suốt + số cùng màu, số dọc trùng điểm đo (offset 0.001 mm), số ngang xếp tầng, chữ không đè nhau. core.rb = Ruby thuần (nhận khối theo hai tường bên song song). Chỉ tường vuông theo trục. Đế chỉ ghi dài + rộng lọt lòng. Bản làm tay trên model thật Nho đã chốt; bản nút CHƯA chạy trên SketchUp thật.

KichThuocMai v1.0.1 (30.12.2026): [Nho] báo nút "có vấn đề" (triệu chứng CHƯA rõ). Sửa theo lượt làm tay trên khối mái phẳng: tách mái theo cạnh dính, nới đỉnh chóp. Nguyên nhân là SUY LUẬN, CHƯA chạy trên SketchUp thật.

KichThuocMai v1.0.2 (30.12.2026): chạy find trên model thật của [Nho] (bản 1.48.0): khối bị gộp với bản copy làm tay, khối giả từ chi tiết công trình. Sửa copy?, khoá gộp, lọc cỡ hộp (Core.limits, theo cỡ mô hình đang làm).

HienTatCa v1.0.0 (30.12.2026): [Nho] ẩn xong khó bỏ ẩn: một nút hiện mọi vật hidden (cả trong definition đang dùng) + bật tag và thư mục tag đang tắt. Nét ẩn nằm trên mặt đang hiện coi là nét giấu cố ý (suy luận) nên hỏi trước. Lưu ý: cũng hiện lại "bản cũ" mà tool khác đã ẩn thay vì xoá. CHƯA chạy trên SketchUp thật.

NetNhat v1.1.0 (30.12.2026): [Nho] ảnh 1 = góc "tụ" kiểu isometric (camera song song, nhiều lựa chọn), ảnh 2-4 = style, tự chỉnh được, nằm chung trong Diễn họa nét nhạt. Đặc tả: dac-ta/dien-hoa-truc-do.md. v1.1.1 ghép từ bản đã thử trên SU 2021 của luồng MCP (góc, style, Trả lại); bấm nút trong bảng, Xuất PNG, lưu style CHƯA thử.
SU 2021: model.delete_attribute KHÔNG xoá được (thử thật), dùng model.attribute_dictionary(DICT).delete_key(k).

CayNguoi v1.0.0 + NetNhat v1.1.2 (30.12.2026): [Nho] đổi góc KHÔNG được xoay công trình (mẫu cộng độ lệch vào hướng đang nhìn). Cây/người thay ngẫu nhiên từ file trắng đen: dac-ta/cay-nguoi.md. Chế độ "một màu chung" (Monochrome) không hiện ảnh cây: chọn "vân vật liệu". CHƯA chạy trên SketchUp thật.

ThepI v1.1.0 (30.12.2026): [Nho] ảnh giàn thép I, "biến toàn bộ thanh sắt i này ngang dài qua thành từng thanh sắt hộp". HIỂU mặc định đổi tất cả thanh (chọn 1 nếu chỉ thanh cánh). Dày thành 8 mm là GIẢ ĐỊNH. CHƯA chạy trên SketchUp thật.

CayNguoi v1.1.0 (30.12.2026): [Nho] chê người đen thui, cây đặc. Người = xám 82+0.63*L trên file GỐC; cây mặc định PNG nét mảnh (tools/CayNguoi/cay-net, bản gốc ThuVien/cay-net). File .skp sửa ngoài SketchUp (zip) mở không được trên SU 2021 (thử thật): muốn đổi màu thì đổi trong SketchUp sau khi nạp.

CayNguoi v1.2.0 (30.12.2026): [Nho] 'cây lấy trên pin mà dùng, đừng tự tạo': không tự vẽ cây/ảnh thay cho ref. Tool nhận thư mục ảnh; bộ cay-net đã chuyển vào _to_delete. Ảnh Pinterest KHÔNG đưa vào kho công khai này.

NetNhat v1.2.0 (30.12.2026): [Nho] chỉnh màu nét cả mô hình và độ dày mảnh. SketchUp không có độ dày chung cho nét: trên màn hình dùng Depth cue + Profiles, ảnh xuất dùng scale_factor. CHƯA chạy trên SketchUp thật.

MCP 2.0 (01.01.2027): [Nho] chốt A+B. Một .mcpb cho SU + Revit (công cụ `chay`, `lenh`), Revit ở KienThucKienTruc Cong-cu/Revit/BoTool.extension (pyRevit). Lệnh có sẵn: tools/CauNoiMCP/lenh_san/. Tool LenhDaLuu = lệnh thành nút. CHƯA chạy trên SU/Revit thật.

MCP 3.0 (01.01.2027): [Nho] muốn rẻ nhất, cả AutoCAD và Photoshop. MỘT công cụ `bim(app, v, code, save_as)`, lệnh tắt mỗi dòng một việc (SU: CauNoiMCP/viec.rb, Revit: lib/viec.py, cùng cú pháp). AutoCAD/Photoshop qua COM (MCP/claude-desktop/server/com.mjs), Photoshop lấy từ kho BoToolPhotoshop MCP/photoshop.jsx; đóng gói bằng MCP/dong_goi_mcp.sh. Giữ mô tả công cụ NGẮN (hiện ~1000 ký tự); cú pháp AutoCAD/Photoshop chỉ gửi khi gọi v="?".

Giao diện bộ v1.60.0 (02.01.2027): giống trang Tải bộ tool trên web (Playfair nhúng base64 trong launcher.html); v1.61.0 Phúc: giữ bố cục, màu, icon cũ, CHỈ đổi tên và phông, không đánh số nhóm, không cỡ chữ lớn. CHƯA chạy trên SketchUp thật.
