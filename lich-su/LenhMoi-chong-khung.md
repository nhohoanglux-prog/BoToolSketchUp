# LenhMoi-chong-khung – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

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

khung_chuan.rb bản 2 (2026-12-19): [Phúc] 'tạo nguyên phương án mới kế bên': script chép CẢ đế + block (mọi vật đang chọn), không chỉ khung. Phương án mới LUÔN nguyên bộ, đặt kế bên không đè. CHƯA chạy trên SketchUp thật.

bao_cat_len_khung.rb bản 2 (2026-12-19): [Phúc] 'chọn vật thể sai, xếp trong Component_49.skp' (file riêng của Phúc, KHÔNG đưa vào kho công khai): script ưu tiên Component#49 (tìm trong model hoặc nạp file từ Tải về/Desktop/Documents), bao cát nhận theo vật liệu sandbag/_21, chân xiên theo hình học. Cấu trúc thật của Component_49 CHƯA biết (không đọc được model.dat), nhận diện là SUY LUẬN. CHƯA chạy trên SketchUp thật.

bao_cat_len_khung.rb (2026-12-19, bản đầu): [Phúc] đặt bao cát lên các khung chuẩn như ref (khoanh đỏ một phương án có nền cam, file 261217 - Model Study - nho.daedfz.dae). Tên group trong .dae bị mất nên không biết phương án nào; script làm cho mọi phương án có 'He chong chuan'. Chân xiên = thanh cao nhất trong khung; hướng ra ngoài = từ đỉnh về chân. CHƯA chạy trên SketchUp thật.
