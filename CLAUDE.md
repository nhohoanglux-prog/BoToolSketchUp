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

## 🧭 ĐỌC ĐÚNG FILE (02.01.2027, đỡ tốn token)
Trước khi sửa tool nào, đọc `lich-su/<Tên>.md` của đúng tool đó (không đọc file khác). Có gì mới về một tool thì ghi vào file đó, KHÔNG ghi vào CLAUDE.md; CLAUDE.md chỉ chứa quy tắc chung. Tool mới: tạo `lich-su/<Tên>.md`.
File hiện có: BaoCaoVatLieu, CatMoHinh, CauNoiMCP, CayMoHinh, CayNguoi, ChayFileRb, DanChay, DanGiay, DauMaiTuong, DayTreo, DoVatLieu, DoiTyLe, DucLoTuong, DungBoiCanh, GhiChu, GiamLag, GiaoCatNangCao, GoChu, HienTatCa, HuongVan, KhoiDongLai, KhoiIn3D, KhoiPhucVatLieu, Khung, KhungGan, KichThuocMai, LenhMoi-chong-khung, LuuGiaoDien, MatBangXien, MauThanhCongCu, NetNhat, NhinThang, OngKinh, PavilionYongding, Scale2Diem, SoVoiNguoi, SuaLoiCat, SuaThanhGo, TamTron, TatThanhCongCu, ThepI, TinhGoTreo, TuLuu, TuongGachCong, VeTrenMat, XuatDAE, dien_tich_tuong.
CHANGELOG.md chỉ giữ dòng mới; cũ ở `lich-su/CHANGELOG-cu.md` (chỉ grep). Đọc bằng `head -20`, không đọc nguyên.

## Quy tắc rút từ các tool (áp dụng khi liên quan)
- (Khung) Quy ước mới: việc làm được bằng tool đang có thì chỉ cách dùng/thêm nút, tránh tạo tool thừa. Đã đề xuất gộp 3 tool kích thước, người dùng chưa chọn. Người dùng thêm: thùng rác giữ ~30 tool, quá thì "xoá luôn" -> làm: chuyển thư mục vào phuc_botool/_to_delete (giữ quy tắc không xoá), ghi default gone để cập nhật không tải lại. CHƯA chạy trên SketchUp thật.
- (LuuGiaoDien) KINH NGHIỆM: không dùng danh sách thả của UI.inputbox với tiếng Việt, dùng HtmlDialog (đã sửa; Scale2Diem dùng danh sách thả đơn vị ASCII nên ổn). Người dùng nói 'chủ yếu mình xuất cho bạn đọc tất cả' => mục đích chính là có file chữ gửi Claude đọc: thêm export_for_claude (một file DocBoiClaude_<giờ>.txt UTF-8: phiên bản, tool, extension, đăng ký lọc + rút gọn hex, 2 file json, thay %USERPROFILE%). Khi người dùng 'xuất' thiết lập/mô hình, ưu tiên file chữ đọc được, gửi vào chat. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) Quy ước: dialog TinhGoTreo phải GỌN, mỗi ô một dòng ngắn, ghi chú dài để trong title/details, không thêm khối chữ dài.
- (TinhGoTreo) BÀI HỌC: v2.8.0 làm mất chkHtml vì script thay đoạn giữa hai hàm; luôn chạy /tmp/jt.js (jsdom: calc + build) trước khi đẩy. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC: khi thêm/sửa loại gỗ trong du-lieu-go.json thì cập nhật cả MATS/WOODS ở đây. Độ bền loại gỗ khung mới là GIẢ ĐỊNH C16. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC: không ẩn ô nhập theo chế độ khác, nếu cần thì tự chuyển chế độ. Người dùng hỏi 'đinh đâu': vít chỉ hiện ở chi tiết đang dựng; vách trước/sau/trái/phải đang tắt (nút viền trắng) nên chỉ thấy đinh ở mặt trên. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC: mọi chi tiết đưa vào báo giá/bản vẽ phải có chỗ trong sơ đồ cắt. Người dùng cũng gửi ảnh bản vẽ tủ quần áo mẫu (mặt đứng, mặt bằng, mặt cắt, chi tiết mối, khung tên, ghi chú) làm kiểu bản vẽ lắp mong muốn: CHƯA làm, chờ xác nhận. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC: số liệu tool hiện phải đối chiếu được bằng Excel công thức; thêm tính toán mới thì thêm vào checkRows. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC: bản vẽ phải trắng đen, đánh số chú thích, không quá 2 tờ. Mọi hình vẽ bằng mm giấy (viewBox 0 0 420 297), tỷ lệ chọn tự động. CHƯA chạy trên SketchUp thật.
- (TinhGoTreo) QUY TẮC của người dùng: MỌI file xuất (báo giá PDF/Excel, bản vẽ) phải TRẮNG ĐEN, không nền màu. Thêm xuất mới thì dùng viền đen, nền trắng, in đậm để nhấn.
- (TinhGoTreo) QUY TẮC: dialog nào lưu trạng thái phải có cờ LOADED, không save trước khi load; ô nhập mới phải thêm vào saveState.
- (KhungGan) TUYỆT ĐỐI không di chuyển/sửa hình của Phúc khi chỉ được nhờ chỉnh khung; khe cách sàn chỉ áp cho thanh ngang dưới. Thanh giữa (chữ "giữa") cách đều thanh trên và dưới.
- (GiaoCatNangCao) QUY TẮC: mọi tool phải báo kết quả rõ (số lượng, hoặc lý do không có gì: chỉ chạm/không chồng). CHƯA chạy trên SketchUp thật.
- (GiaoCatNangCao) QUY TẮC: danh sách kiểu/tiêu đề phải là HÀM, không phải hằng số (lặp lại bài KhungGan v1.2.0). Luôn mở với kiểu mặc định chọn sẵn, nút chính cố định ở đáy hộp thoại.
- (dien_tich_tuong) QUY TẮC: chú thích 'tường' chỉ áp cho đúng loại vật Phúc nêu (tấm trong suốt có chữ tên), KHÔNG có cách dự phòng quét hết; chú thích diện tích = chữ 3D (add_3d_text) dưới chữ tên, không dùng Text 2D/Dimension rải khắp. Luôn kèm file xoá chú thích. CHƯA chạy trên SketchUp thật.
- (dien_tich_tuong) QUY TẮC: mọi số đo diện tích phải đối chiếu số Phúc tự đo trên ảnh (B1 12,96 khớp). CHƯA chạy trên SketchUp thật.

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


## Cách người dùng gọi (2026-12-05)
"Bộ Tool SketchUp" = KHUNG (bảng: tìm không dấu, nhóm, mô tả, phiên bản/ngày, nút Cập nhật, cài 1 file .rbz) + các TOOL.
Khi liệt kê phải nói cả khung. "Diễn họa mặt cắt trắng đen" = Mặt bằng xiên. Gu thứ hai: vẽ tay (nền giấy, nét chì
mảnh phân cấp, xoay 45°, cắt đậm, người + cây, bút bi xanh).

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

[Phúc] 2026-12-13: tool ít dùng thì KHÔNG đặt nút ra thanh ngoài, chỉ để trong bảng Bộ Tool (khung v1.15.1).

[Phúc] 2026-12-13 (khung v1.16.0): template thanh công cụ phải nằm TRONG tab Extensions, không làm tool riêng. MauThanhCongCu chỉ còn là mã nền, ẩn khỏi bảng.

[Phúc] 2026-12-13: cập nhật thành công thì KHÔNG bật hộp thông báo (khung v1.16.1).

[Phúc] 2026-12-13 (v1.16.2): mở file khác trong SU 2022 thanh plugin hiện lại. Nguyên nhân CHƯA xác nhận (suy luận: plugin tự .show, hoặc chưa bấm tool tắt). Thêm AppObserver + áp lại 1/4/12/30 s. CHƯA chạy trên SketchUp thật.

LỖI ĐÃ MẮC (v1.16.0–1.16.2): ẩn tool khỏi `tools` làm `diff` tưởng là tool mới, báo cập nhật mãi. Muốn ẩn tool: chỉ lọc ở `tools`, `diff` dùng `all_tools`; trước khi giao thử diff(capnhat.json) phải rỗng.

[Phúc] 2026-12-13: cuối bảng phải hiện GIỜ cập nhật (v1.16.5; dong_goi.py tự ghi giờ VN vào @date khi phiên bản bộ đổi).

## [Phúc 2026-12-14] KHÔNG BẮT PHÚC TẢI FILE
Mỗi script .rb làm riêng cho Phúc: thêm file `LenhMoi/<ten_khong_dau>.rb` và chèn một mục vào ĐẦU `LenhMoi/danh_sach.json` ({file, ten, ngay}), giữ tối đa 6 mục (mục cũ rời danh sách), đẩy lên main; Phúc bấm tool "Chạy lệnh mới của Claude" rồi bấm Chạy (không cần cập nhật bộ). Script phải chạy lại được sau khi hoàn tác. Kho CÔNG KHAI: không đưa dữ liệu riêng vào script. Vẫn viết Ruby 2.7, chạy ruby -c.

## 🔴 CHỌN MODEL (Phúc, 26.12.2026, thay bản 14.12)
- **Chỉ dùng Sonnet** (kể cả khi mở luồng mới hay giao việc cho subagent). Không dùng Opus, Haiku hay model khác.
- Ngoại lệ duy nhất: chính Phúc tự chọn hoặc yêu cầu model khác.
- AI không tự đổi được model của đoạn chat: chat đang chạy model khác mà Phúc không chọn thì nhắc 1 dòng để đổi.

Từ khoá tìm tool (2026-12-17): [Phúc] hay quên tên tool. Đầu main.rb có thể thêm dòng @keywords (từ gợi nhớ, cách nhau dấu phẩy), ô tìm đọc cả dòng này. Tool mới nên có.

## [Phúc 2026-12-19] SCRIPT KHÔNG BẮT CHỌN ĐỐI TƯỢNG
Script LenhMoi tuyệt đối không dùng vùng chọn (model.selection) làm điều kiện hay đầu vào: tự tìm trong toàn model (nhóm cấp ngoài đang hiện, theo hệ chống/tên/vị trí), tự tạo bản mới đặt kế bên không đè, tự xoá bản cũ do chính nó tạo (attribute nhãn). Chọn nhầm hay không chọn không được làm script hỏng. Đã sửa khung_chuan, khung_day, chu_a_day_du, dung_8_de_vang.

## ⛔🔴 [Phúc 2026-12-19, 'lần cuối cùng', CỰC KỲ QUAN TRỌNG] SCRIPT CHẠY ĐỘC LẬP
Mỗi script .rb phải chạy một mình: KHÔNG bắt chọn đối tượng, KHÔNG bắt chạy script khác trước. Thiếu thành phần thì tự dựng trong cùng lần chạy (một bước undo). Cách chạy trong bảng rườm rà thì xuất sẵn MỘT file .rb hoàn chỉnh tên rõ nghĩa để Phúc thả vào luôn (vẫn đăng ký trong LenhMoi/danh_sach.json). Trước khi giao grep `selection` và 'chạy ... trước'. Ví dụ: LenhMoi/phuong_an_moi_khung_chuan_bao_cat.rb (khung chuẩn + bao cát một lần). Đủ: kho KienThucKienTruc quy-tac-dung-hinh-sketchup.md mục 5.

⛔ [Phúc 2026-12-21] TƯỜNG VẬT THỂ CỦA CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG (chỉnh là đổi cả mô hình): tool chỉ đọc, chữ chú thích đặt trong group riêng bên ngoài, trước/sau phải so số mặt/cạnh/diện tích/vị trí. Mẫu: LenhMoi/dien_tich_tuong.rb (diện tích từng tường, xuất bảng dán Google Sheet 'Bảng dự toán - Nhà máy 324').

## ⛔🔴 [Phúc 2026-12-21] CHỈ GIAO FILE .rb TẢI ĐƯỢC (THAY quy tắc 'không bắt tải file' ngày 14.12)
Phúc: 'tôi kêu bạn gửi file rb tôi paste vô chứ đâu có kêu bạn vô Chạy lệnh mới, từ giờ chỉ nhớ tải file rb'. Mọi script SketchUp làm riêng: LUÔN lưu file .rb vào /mnt/project-files/sketchup/ và đính kèm trong tin nhắn để Phúc tải/thả; KHÔNG bảo Phúc dùng bảng 'Chạy lệnh mới của Claude'. Vẫn có thể giữ bản trong LenhMoi/ để lưu trữ, nhưng không coi đó là cách giao.

## [Phúc 25.12.2026] Spec-kit
Tool mới, tính năng nhiều bước, lỗi sửa mãi chưa xong: viết đặc tả trước theo kho KienThucKienTruc `He-thong/skills/spec-kit/SKILL.md`. Việc nhỏ thì không dùng. Kho này công khai: đặc tả không ghi thông tin riêng.
