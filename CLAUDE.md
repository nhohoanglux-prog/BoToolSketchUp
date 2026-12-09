# BoToolSketchUp – ghi chú cho Claude

Đọc file này thay vì đọc lại lịch sử chat dài.

## LƯU Ý HÀNG ĐẦU (người dùng yêu cầu 2026-12-09)
**LUÔN XUẤT RA FILE `.rb`** để người dùng bỏ vào SketchUp (tool "Chạy file .rb"). Không giao `.dae` hay định dạng khác thay cho `.rb`,
trừ khi người dùng tự yêu cầu. Trước khi giao phải kiểm file chạy được với cỡ mô hình thật (phương án của họ có hàng trăm nghìn
tam giác; đừng đặt mức chặn khiến file vô dụng). HIỂU (suy luận): áp cho mô hình/thao tác làm riêng; tool dùng lâu dài vẫn đưa vào Bộ Tool.

## Người dùng (phúc)
- Luôn trả lời bằng tiếng Việt có dấu đầy đủ. Hỏi vài câu ngắn để hiểu đúng trước khi làm.
- Không rành code: mỗi lần giao chỉ gửi MỘT file zip + hướng dẫn ngắn, từng bước.
- SketchUp 2021 trên Windows 11, làm kiến trúc.

## MỖI PHẦN MỀM MỘT KHO (người dùng yêu cầu 2026-11-26)
Người dùng hay chia sẻ bộ tool cho người khác, nên mỗi phần mềm có kho GitHub riêng:
- Photoshop: nhohoanglux-prog/BoToolPhotoshop (panel Tool Launcher, tool .jsx). KHÔNG đổi tên kho đó (panel cập nhật theo tên).
- SketchUp: kho này, nhohoanglux-prog/BoToolSketchUp (công khai).
- Phần mềm mới (InDesign, AutoCAD…) thì tạo kho mới BoTool<TênPhầnMềm>, có CLAUDE.md + CHANGELOG.md riêng.
Không để code SketchUp vào kho Photoshop và ngược lại.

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

## Thêm tool mới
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
   BẮT BUỘC vẽ icon riêng tools/<Id>/icon.svg (48x48, nền màu bo góc, hình trắng/vàng đúng việc tool làm); dong_goi.py chặn nếu thiếu.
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
