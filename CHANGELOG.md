# Nhật ký cập nhật – BoToolSketchUp

Dòng dạng `- Bộ Tool SketchUp v<phiên bản>: ...` (bảng) hoặc `- <TênThưMụcTool> v<phiên bản>: ...` (tool); bảng hiện dòng này trong khung "Có bản mới".

## 2026-12-07
- TinhGoTreo v2.10.0: THÊM 4 HÌNH KIỂU GÓC GIAO ngay trong tool (bấm hình để chọn): A tấm trên trùm lên vách; B tấm lọt, vách ngang (theo Dài) chạy suốt; C tấm lọt, vách dọc (theo Rộng) chạy suốt; D như B và thụt mặt trên 14 mm. Kiểu C là chức năng mới: tấm trái/phải dài ra che đầu tấm trước/sau, vít cạnh đứng đổi chiều theo. Hình là vẽ minh họa, không phải ảnh chụp.
- TinhGoTreo v2.9.1: ĐẦU VÍT CHÌM, mặt trên ngang mép gỗ, không lồi ra (trước đó đầu nhô 1,3 lần bán kính). Đầu vít nằm sâu vào trong tấm; chỉ cao hơn mặt gỗ 0,05 lần bán kính (khoảng 0,1 mm) để mặt không nhấp nháy.
- TinhGoTreo v2.9.0: SỬA LỖI v2.8.0 (bảng 'số đo để đối chiếu' bị mất khi làm gọn, dialog không tính ra kết quả). (1) Số Dài/Rộng/Cao nhập là kích thước NGOÀI của hộp gỗ (đã gồm độ dày tấm; chọn được 'khối bên trong' như cũ): nhập 2400×1200×100 ra đúng 2400×1200×100, không còn 2436/118. (2) Ô 'Thụt mặt trên xuống' nổi bật (viền cam) + ô 'Lớp chèn: foamex, thạch cao' (dày mm): báo vừa khít/còn trống/vượt so với hố thụt, bỏ trống ô thụt thì lấy bằng tổng lớp; dựng thêm group 'Lớp chèn' (từng lớp một khối). (3) Kiểm tra VÍT theo mô hình Johansen kiểu EN 1995-1-1 (nhổ hoặc cắt, chọn nhóm vít): % sử dụng, số vít tối thiểu, SỐ AN TOÀN thực và số cần đạt = hệ số tải × γM / kmod, kèm cơ sở và giả định. (4) Vít vẽ có ĐẦU tròn nhô ra mặt tấm nên nhìn thấy.
- TinhGoTreo v2.8.0: (1) GỢI Ý SỐ THANH TỐI THIỂU để đạt uốn, cắt, võng với mặt cắt đang nhập, ghi ngay dưới kết quả kiểm tra (kèm khoảng cách tim lớn nhất) hoặc báo không số nào đạt thì tăng mặt cắt/giảm tải. (2) GỌN giao diện: số thanh ngang/dọc chung một dòng, ô vít chung một dòng, kết quả vít thu thành một dòng bấm xem chi tiết, ghi chú dài chuyển vào chú thích khi rê chuột, rút ngắn nhãn.
- TinhGoTreo v2.7.1: (ghi nhầm: bản này CHƯA đổi giao diện, chỉ tăng số phiên bản; phần gọn giao diện nằm ở v2.8.0).
- TinhGoTreo v2.7.0: SỬA chiều cao (nhập 100 ra 118 vì tấm trên trùm lên cộng thêm 18). Thêm ô 'Tấm mặt trên': 'Lọt trong 4 vách' (mặc định, cao tổng = số nhập) hoặc 'Trùm lên trên' (kiểu cũ), và ô 'Thụt mặt trên xuống, mm' để chừa hố chèn foamex, đắp thạch cao. Khung đỡ và vít tự hạ xuống theo; vít mới: vách bắt vào mép tấm trên.
- TinhGoTreo v2.6.0: ghi SỐ ĐO KIỂM TRA lên mô hình dựng ra (ô 'ghi số đo lên mô hình', mặc định bật): group 'Số đo kiểm tra' có kích thước Dài/Rộng/Cao tổng thể, Dài × Rộng từng tấm và độ dày; số do SketchUp đo từ hình thật. Trong tool có 'Bảng số đo để đối chiếu' (khối đế, kích thước ngoài, từng mặt, khung) kèm số chia theo tỷ lệ 1/N.
- TinhGoTreo v2.5.0: (1) ô SỐ THANH NGANG (chạy theo Dài X) và SỐ THANH DỌC (chạy theo Rộng Y), tính cả thanh biên, tối thiểu 2, 0 = tự tính; thay cho ô 'Số thanh đỡ' của v2.4.0; khi đã gõ thì bỏ qua ô hướng và khoảng cách tim. (2) Mục 'Liên kết: vít': tính số vít, chiều dài (khoảng 2,5 lần dày tấm, làm tròn lên cỡ thông dụng), khoảng cách, theo 4 loại mối (cạnh đứng giáp mí, mép tấm trên/đáy xuống tấm vách, tấm trên xuống khung, tấm vách vào khung), kèm cách liên kết (khoan mồi, chìm đầu, keo) và dựng vít (thân trụ đơn giản, group 'Vít') vào mô hình, tối đa 1200 con.
- TinhGoTreo v2.4.0: nhập thẳng SỐ thanh đỡ (tính cả 2 thanh ở đầu; 0 = tính theo khoảng cách tim, khi nhập số thì ô khoảng cách không còn bắt buộc) và, ở chế độ lưới, SỐ thanh dài. Khe giữa 2 thanh phải > 0, quá dày thì báo không tính được.
- TinhGoTreo v2.3.1: SỬA LỖI góc ghép sai (tấm trái/phải/trước/sau bị đẩy ngược vào trong khối, hở bậc và lệch ở góc, người dùng gửi ảnh): mỗi tấm và thanh giờ dựng bằng hộp 6 mặt, mặt trước hướng ra ngoài, không còn dùng pushpull. Toạ độ các tấm kiểm lại: khớp phẳng ở mọi góc (top/front/back/left/right, dày 18).
- TinhGoTreo v2.3.0: nút Dựng đặt cụm tấm + khung KẾ BÊN khối đế (dọc trục X riêng của khối, có ô tick bỏ để dựng đè lên) và tự đổ vật liệu gỗ (tấm: 'Gỗ tấm (tool Tính gỗ)' màu gỗ sáng; khung: 'Gỗ khung (tool Tính gỗ)' màu gỗ đậm). Mới chỉ có màu, chưa có ảnh vân gỗ.
- TinhGoTreo v2.2.0: chọn HƯỚNG thanh đỡ (tự động / chạy ngang theo X / chạy dọc theo Y / lưới ngang + dọc có ô khoảng cách thanh dọc); kết quả ghi rõ hướng và số thanh đỡ + thanh dài; thông số bắt buộc có viền cam và dấu *, ô thiếu hoặc bằng 0 viền đỏ kèm dòng 'Thiếu thông số bắt buộc'. Chế độ lưới chỉ kiểm thanh đỡ ngắn, thanh dài chưa kiểm.
- TinhGoTreo v2.1.0: tính độ dày từng tấm khi ghép thực tế: mỗi tấm nhô ra ngoài khối đúng bằng độ dày, mặt trên/đáy và trước/sau phủ qua mép tấm kế bên, tấm trái/phải nằm giữa (hết hở góc); số tấm, diện tích, khối lượng, hình trục đo và phần dựng vào mô hình đều theo kích thước đã cộng dày; có dòng 'Kích thước ngoài sau khi ốp'.
- TinhGoTreo v2.0.1: tấm gỗ trong hình trục đo thành màu vàng hơi trong suốt (cam nhạt cho mảnh cắt) để thấy thanh đỡ bên dưới.
- TinhGoTreo v2.0.0: gọn lại và thêm KHUNG ĐỠ. Hình trục đo sắp tấm + thanh biên + thanh đỡ (có tách lớp), kết quả rút còn tấm cần mua, khối lượng, số thanh, kiểm tra uốn/cắt/võng, lực mỗi móc; thông số gỗ/hệ số gom vào mục nâng cao, sơ đồ cắt chi tiết thu gọn; nút dựng cả tấm lẫn khung vào mô hình. SỬA LỖI ĐO: bỏ kích thước, chữ, đường dựng khỏi hộp bao (trước đó ra 3202×2740 thay vì 2400×1200); sửa chữ chồng '0×0' trên sơ đồ cắt và bỏ dấu chấm phân cách nghìn.
- TinhGoTreo v1.1.0: đo và dựng theo TRỤC RIÊNG của khối (group/component đang chọn), nên khối xoay nghiêng vẫn ra đúng 2400×1200… thay vì hộp bao phình ra theo trục mô hình; các tấm dựng xoay đúng hướng khối. Chọn nhiều vật vẫn đo theo trục mô hình và có báo trong tool.
- TinhGoTreo v1.0.0: tool mới Tính gỗ dàn tấm và khung treo. Đo khối đế đang chọn (kèm tỷ lệ 1/N), ô nhập khổ tấm/dày/khối lượng riêng/khe/hao mạch cưa; dàn tấm từng mặt (tự chọn chiều đặt ít mảnh), xếp mảnh lên tấm để ra số tấm, hao hụt, sơ đồ cắt, khối lượng; kiểm tra dầm khung treo (uốn, cắt, võng, lực mỗi điểm treo, gợi ý tiết diện) theo EN 338 C16/C24; nút dựng các tấm vào mô hình. Nguồn và giả định ghi trong tool.
- XuatDAE v1.2.0: bấm tool hỏi Có (xuất khối ra .dae) / Không (xuất file chữ thiết lập để gửi Claude đọc). Phần xuất file chữ chuyển từ LuuGiaoDien sang đây, dùng lại hàm đọc đăng ký của LuuGiaoDien.
- LuuGiaoDien v1.2.2: bỏ khung và nút xuất cho Claude (người dùng: không để chung với template), chỉ còn lưu/nạp giao diện.
- Bộ Tool SketchUp v1.7.1: mục "🗑 Thùng rác" (tool đã xoá, có Lấy lại) luôn hiện ở cuối bảng, kể cả khi trống, kèm hướng dẫn.
- LuuGiaoDien v1.2.1: file xuất cho Claude có thêm danh sách tool đã xoá (thùng rác + đã loại hẳn).
- LuuGiaoDien v1.2.0: sửa lỗi mất chữ (UI.inputbox làm mất dấu tiếng Việt trong danh sách chọn) bằng bảng riêng; thêm nút "Xuất cho Claude đọc": một file chữ gom phiên bản SketchUp, tool, extension, thanh công cụ/khay/phím tắt (bỏ giấy phép, thay tên người dùng).
- Bộ Tool SketchUp v1.7.0: tự cập nhật khi mở SketchUp (ô "Tự cập nhật khi mở SketchUp", mặc định bật): 5 giây sau khi mở tự kiểm tra GitHub, có bản mới thì tải và nạp luôn, không cần bấm; báo bằng thanh trạng thái và một dòng khi mở bảng. Lỗi mạng thì im lặng.
- Bộ Tool SketchUp v1.6.0: (1) ghim tool 📌 lên "Thanh Tool" nhỏ chỉ có icon (cửa sổ nhỏ kéo đặt chỗ nào cũng được, nhớ vị trí, tự mở lại khi mở SketchUp); (2) ô "Tự đóng bảng khi chạy tool" (mặc định bật) để khỏi phải tắt 2 cửa sổ; (3) nút ↩ Hoàn tác chuyển thành dải mảnh ở mép trên, đẩy nội dung xuống, không còn che ô tìm kiếm.
- LuuGiaoDien v1.0.0: tool mới "Lưu giao diện SketchUp": lưu thanh công cụ, khay Tray, phím tắt (đăng ký Windows đã lọc bỏ phần nhạy cảm + 2 file json) thành thư mục kèm NapGiaoDien.bat để chép sang máy khác.
- DoiTyLe v1.1.0: thêm khung "⚡ Nhanh": chọn vật rồi thu nhỏ thẳng về 1/N (mặc định 1/150), không cần nhập cạnh a; vật đang ở 1/1 (hoặc 1/M tự nhập); chọn mặt/cạnh rời thì tự gom group; nhớ số lần trước.
- XuatDAE v1.1.1: sửa hộp thoại lỗi hiện 2 lần (hẹn giờ bị SketchUp gọi lại khi hộp thoại mở): dừng hẹn giờ ngay khi chạy + khoá chạy lại.
- MatBangXien v1.7.1: cùng lỗi hẹn giờ ở hộp thoại "Đã xuất … Mở thư mục?", sửa tương tự.
- XuatDAE v1.1.0: sửa lỗi "SketchUp không xuất được file DAE": thử lần lượt 4 cách (đủ tuỳ chọn, chỉ vùng chọn, không ảnh, xuất qua thư mục tạm tên không dấu rồi chép về); báo đã dùng cách nào và đường dẫn khi vẫn lỗi.
- DoVatLieu v1.10.0: thêm nhóm mẫu "Kính / Mica" (kính trong, xanh nhạt, xanh lục, khói xám, mờ; mica trong, sữa, đen mờ, cam, xanh dương) có độ trong suốt (alpha).
- KhoiPhucVatLieu v1.1.0: chặn khi chọn nhầm báo cáo của BẢN LỖI (quá nhiều mặt dùng vật liệu nhầm); hộp thoại luôn hiện số mặt trong báo cáo, số mặt nhầm trong mô hình đang mở, kể cả khi ra 0 để chẩn đoán.
- KhoiPhucVatLieu v1.0.0: tool mới "Khôi phục vật liệu từ báo cáo": chọn file …_BaoCao_goc.json của bản gốc, trả lại vật liệu cũ cho các mặt đang bị đổ nhầm một vật liệu (so hình dạng từng nhóm); tự lưu bản dự phòng, hỏi xác nhận, nhóm đã đổi hình so với bản gốc giữ nguyên.
- BaoCaoVatLieu v1.0.0: tool mới "Báo cáo vật liệu (chỉ đọc)": bấm một nút, gõ nhãn (goc/loi), xuất <tên file>_BaoCao_<nhãn>.txt và .json cạnh file .skp ghi mỗi vật liệu dùng cho bao nhiêu mặt từng tấm; không sửa mô hình.
- Bộ Tool SketchUp v1.5.0: nút "↩ Hoàn tác" và "↪" tự hiện ở góc trên phải MỌI bảng của Bộ Tool (kể cả bảng này), bấm là hoàn tác 1 bước như Ctrl+Z, dùng khi Ctrl+Z không ăn vì đang bấm trong bảng.
- DoVatLieu v1.9.0: ô "Chỉ đổ người, giữ nguyên mọi thứ khác" (mặc định bật khi nhận diện người: tường, nền... không bị đổi); tự lưu bản dự phòng <tên file>_TruocKhiDo/TruocKhiDo.skp trước mỗi lần đổ; sửa: chỉ hủy thao tác khi tool đang mở thao tác (tránh hoàn tác nhầm bước trước).
- DoVatLieu v1.8.0: thêm vật liệu mẫu có ảnh map thật "Đất nung đỏ (ảnh map)" (nhóm "Ảnh map" trong Thư viện mẫu, ảnh người dùng gửi, ô vân rộng ~0,8 m).
- DoVatLieu v1.7.0: ô xem trước của vật liệu có ảnh vân là ảnh map thật (SketchUp vẽ ảnh nhỏ, gửi dần từng đợt 10 cái); sửa ô xem trước bị phủ sọc chéo che màu.
- DoVatLieu v1.6.0: ô "Nhận diện hình người, đổ màu riêng" (chọn màu cho người, nút "Đếm thử người nhận diện được"): nhận theo tên có chữ nguoi/people/person/man/woman hoặc component quay về camera cao 1,0–2,2 m; phần còn lại đổ vật liệu chính, cây vẫn được chừa.
- DoVatLieu v1.5.0: thêm "Thư viện mẫu" (thép, phun sơn, phun hạt màu, bảng màu gồm màu đất nung): bấm ô màu là tạo vật liệu trong mô hình; danh sách vật liệu có ô màu xem trước bên cạnh tên, vật liệu có ảnh vân có dấu ▦.

## 2026-12-05
- Bộ Tool SketchUp v1.4.0: nút "✎ Sửa" để xoá tool vào "🗑 Thùng rác" (giữ 30 tool, lấy lại được; quá 30 thì tool cũ nhất chuyển vào _to_delete).
- SuaThanhGo v1.0.0: tool mới "Sửa 1 thanh gỗ": bấm thanh, gõ số mới, chỉ thanh đó đổi tại chỗ; chữ và dim cũ được ẩn, không xoá.
- Bộ Tool SketchUp v1.3.0: mỗi tool có icon màu riêng (tools/<Id>/icon.svg).
- ChayFileRb v1.0.0: tool mới "Chạy file .rb (kéo thả)": thả file vào bảng là chạy, hiện kết quả và lỗi.
- Scale2Diem v1.0.0: tool mới "Scale ảnh theo 2 điểm": bấm 2 điểm trên ảnh/group, gõ kích thước thật (mm/cm/m).
- TuLuu v1.1.0: mặc định giữ một bản sao tên có giờ, đè bản cũ; mỗi lần Ctrl+S cũng cập nhật bản này.
- GhiChu v1.0.0: tool mới tắt, bật, xoá chữ ghi chú và đường kích thước theo vật đang chọn hoặc cả mô hình.
- Bộ Tool SketchUp v1.2.0: tự khởi động tool Tự lưu khi mở SketchUp nếu đang bật.
- TuLuu v1.0.0: tool mới "Tự lưu 5 phút": lưu bản sao có ngày giờ (tuỳ chọn lưu đè), không tự xoá.
- DoVatLieu v1.4.0: hàng nút vật liệu dùng gần đây (có ô màu), bấm để chọn nhanh.
- DoVatLieu v1.3.0: ô gõ tìm vật liệu (không cần dấu).
- DoVatLieu v1.2.0: thêm nút "Hút vật liệu" (bấm vào mặt mẫu trong mô hình).
- DoVatLieu v1.1.0: sửa lỗi đổ một phương án làm các bản copy khác đổi theo (mặc định chỉ đổi vật đang chọn).
- HuongVan v1.2.0: chỉnh vân trên vật đang chọn không còn làm đổi các bản copy khác.
- DoVatLieu v1.0.0: tool mới "Đổ một vật liệu" cho vật đang chọn hoặc cả mô hình, đi sâu group/component, chừa cây người.
- HuongVan v1.1.0: kéo chuột trong mô hình để chỉ hướng vân; hỏi lại khi sắp chỉnh hơn 500 mặt.
- HuongVan v1.0.0: tool mới "Chỉnh hướng vân": xoay vân các mặt đang chọn về cùng góc, nối liền mạch, lấy góc từ cạnh, gộp vật liệu.
- GiamLag v1.0.0: tool mới "Giảm lag": chế độ dựng nhẹ, ẩn cây người, soi component và ảnh vật liệu nặng, trả như cũ.
- SuaLoiCat v1.0.0: tool mới "Sửa lỗi cắt hình": lùi camera, tắt/bật mặt cắt, chọn vật lạc xa, trả góc nhìn, lưu scene.
- TuongGachCong v1.8.0: thêm bảng kích thước gạch và mạch vữa (mô hình + thật), hình chi tiết có số đo, bảng cắt theo chiều dài; sửa mạch ngang cho đúng bằng số nhập.
- TuongGachCong v1.7.0: thêm kiểu "Rỗng xen hàng" (hàng viên dọc liền nhau, hàng viên ngang đặt thưa, mạch thẳng cột), chọn 1 hoặc 2 lớp dọc, nút mẫu ★.
- TuongGachCong v1.6.0: thêm 3 kiểu hở theo ảnh Brick Studies: đan hở (2 viên dọc + 1 ngang), lưới lỗ vuông một lớp, dải xoi lỗ thông gió; ô chỉnh khe hở; 3 mẫu bấm sẵn.
- TuongGachCong v1.5.0: xếp nhiều tầng (mỗi tầng một chiều cao, kiểu xây, độ thụt), thêm kiểu xen dài ngắn cùng hàng (Flemish), dãy vòm nhọn ở chân tường, hình xem trước mặt đứng ngay trong tool, 2 mẫu sẵn.
- SoVoiNguoi v1.0.0: tool mới "So với người (mang vác)" trong nhóm Kiến thức kiến trúc › 324 Praxis: đo vật, so với người, ước tính cân nặng, số người khiêng, qua cửa, đặt hình người cạnh vật.
- DoiTyLe v1.0.0: tool mới, đo cạnh a, so kích thước gốc ra tỷ lệ 1/?, scale vật đang chọn về 1/N (giữ bản gốc).
- TuongGachCong v1.4.0: bảng tính hiện cạnh gốc, cạnh mini và tỷ lệ 1/? của từng cạnh viên gạch.
- XuatDAE v1.0.0: tool mới "Xuất khối chọn ra DAE" (nhóm Xuất file): chọn khối rồi bấm, xuất riêng phần đang chọn, không cần chép sang file mới; hỏi có kèm ảnh vật liệu không.
- MatBangXien v1.7.0: chọn kiểu "Vẽ tay chì" hoặc "Bút bi xanh" thì tự xoay mặt bằng 45° và đổ thẳng xuống; chọn lại "Như ref" thì trả về xoay 0°, đổ xuống phải.
- TuongGachCong v1.3.0: thêm nút "Xếp theo đường đã chọn": chọn các cạnh chân tường (cong, thẳng, vòng tròn) trong mô hình, tool xếp gạch so le ngay tại chỗ theo bề dày và chiều cao đã nhập; tường cũ giữ nguyên.
- TuongGachCong v1.2.0: thêm ô "Kiểu xây" theo cách thợ xếp thật: 3 dọc 1 ngang (mặc định), 5 dọc 1 ngang, 1 dọc 1 ngang (kiểu Anh), toàn ngang (hợp tường cong), toàn dọc; hàng ngang quay đầu gạch ra mặt tường để khoá các lớp.
- TuongGachCong v1.1.0: gạch lớp trước và lớp sau so le đều nửa viên suốt đường cong (trước đây mạch bị trôi, có chỗ trùng); viên lớp trong được gọt ngắn hơn, tool ghi chiều dài viên từng lớp.
- TuongGachCong v1.0.0: tool mới "Tường gạch cong (mô hình)" (bản demo): nhập tường thật (bán kính, bề dày 400, cao, góc cung, 360 là vòng tròn), gạch thật 180×80×40 và tỷ lệ (mặc định 1/3); tự tính viên cắt, gọt bề rộng cho khít bề dày, xếp so le theo đường cong, đếm viên nguyên, viên cắt ngắn và số gạch cần mua.
- Hướng dẫn cài (HuongDan.txt): rút còn 5 bước, thêm mô tả tool Tường gạch cong.

## 2026-11-26
- MatBangXien v1.6.0: bớt nguy cơ SketchUp treo/sập với mô hình nặng: tự lưu file trước khi Dựng và trước khi Xuất (tắt được bằng ô "Tự lưu file…"); khi xuất thì ẩn tạm phần còn lại của mô hình, tắt bóng đổ, xuất xong hiện lại như cũ; trước khi Xuất PDF báo số mặt phải vẽ và hỏi lại, khuyên dùng PNG nét 1× vì an toàn hơn.
- MatBangXien v1.5.0: có khung tiến độ dưới đáy hộp thoại khi Dựng / Xuất PNG / Xuất PDF: đang làm bước nào (ví dụ "Bước 2/5: Chép mô hình"), thanh chạy, số giây đã chạy, vòng xoay báo đang bận; xong thì báo "✓ Xong" màu xanh, lỗi thì báo đỏ kèm lý do; thanh trạng thái dưới đáy SketchUp cũng ghi bước đang làm; khi đổi thông số hiện "Đang cập nhật bản xiên…".
- Bộ Tool SketchUp v1.1.0: lúc cập nhật hiện đang tải bao nhiêu file (cả trên thanh trạng thái SketchUp).
- MatBangXien v1.4.0: nét tinh hơn khi xuất: PNG có ô "Nét khi xuất" (mặc định Tinh, mảnh 1×, trước đây SketchUp tự nhân đôi độ dày nét khi xuất ảnh lớn); thêm nút "Xuất PDF vector" (phóng to bao nhiêu nét vẫn mảnh, độ dày nét thường và nét cắt chỉnh bằng mm); kiểu "Như ref" mặc định nét mảnh hơn.
- Bộ Tool SketchUp v1.0.0: bộ tool SketchUp giống bộ Photoshop: cài 1 file BoToolSketchUp.rbz, mở bảng (Extensions > Bộ Tool SketchUp hoặc nút trên thanh công cụ) là thấy mọi tool, có ô tìm kiếm (gõ không dấu được), chia nhóm, mô tả, phiên bản, bấm là chạy; nút "⬇ Cập nhật" tải bản mới của bảng và mọi tool về ngay, tool mới thêm sau cũng tự hiện.
- MatBangXien v1.3.0: chuyển vào Bộ Tool SketchUp (mở từ bảng tool, cập nhật chung bằng nút của bảng); bản cài riêng cũ tự được tắt.
- MatBangXien v1.2.0: chuyển sang kho riêng BoToolSketchUp (chỉ chứa tool SketchUp, chia sẻ cho người khác không kèm tool Photoshop). Cài lại file .rbz một lần, từ nay cập nhật bằng nút trong hộp thoại như cũ.
- MatBangXien v1.1.0: tự cập nhật như panel Photoshop: mở công cụ là tự kiểm tra, có bản mới thì hiện khung "🔔 Có bản mới", bấm "⬇ Cập nhật ngay" rồi tắt mở lại SketchUp; link "Kiểm tra cập nhật" để kiểm tra tay. (khi còn ở kho BoToolPhotoshop)
- MatBangXien v1.0.0: plugin SketchUp mới (cài bằng file MatBangXien.rbz): biến mô hình thành ảnh mặt bằng xiên kiểu axonometric: chọn cao độ cắt (gõ số, bấm vào mô hình, hoặc nhiều tầng), góc xiên 15–75° hay tự gõ, hướng đổ, xoay mặt bằng; 8 kiểu hiển thị (nền đen cắt trắng như ref, vẽ tay chì, bút bi xanh...), xuất PNG. (khi còn ở kho BoToolPhotoshop)
