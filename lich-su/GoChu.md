# GoChu – lịch sử, quyết định (tách từ CLAUDE.md, cũ ở trên, mới ở dưới)

GoChu v1.0.0 (2026-12-19): [Phúc] muốn tool gõ text theo font tự chọn (ví dụ Montserrat, LHanoienne), bấm tạo rồi kéo scale trên màn hình. HIỂU (suy luận, chưa hỏi lại): chữ 3D một group; Tool Placer hai bước (đặt, rồi kéo chuột scale với đầu phải chữ bám chuột, gõ số = cao chữ mm); lưu thiết lập ở Sketchup default PhucBoTool/GoChu. Font không có thì SketchUp lặng lẽ dùng font khác (không dò được). Chữ một dòng. Bộ v1.37.0. CHƯA chạy trên SketchUp thật.

GoChu v1.1.0 (2026-12-19): [Phúc] báo thiếu font LHanoienne trong ô Font. Nguyên nhân (suy luận): datalist chỉ hiện mục khớp chữ đang gõ. Kho nào cũng không có file font LHanoienne. Nay đọc font cài trong Windows bằng PowerShell, hiện hộp chọn + báo đã cài/chưa cài. Muốn dùng LHanoienne: Phúc cài file font vào Windows (nếu muốn tool tự nạp thì phải gửi file font, chưa có). Bộ v1.37.1. CHƯA chạy trên SketchUp thật.

GoChu v1.2.0 (2026-12-19): [Phúc] 'chỉ thể hiện 3 font timenew, arial, monsreat, lhnoi' (kể 4 tên, HIỂU hiện cả 4): Times New Roman, Arial, Montserrat, LHanoienne; bỏ danh sách mọi font. Font chưa cài ghi (CHƯA cài). Bộ v1.37.2. CHƯA chạy trên SketchUp thật.

Font LHanoienne (2026-12-19): [Phúc] đã cài trên laptop; file .otf lưu ở kho RIÊNG TƯ KienThucKienTruc `324-Praxis/Font/` (bản quyền Manh Nguyen, KHÔNG đưa vào kho công khai này). Máy khác phải cài tay thì GoChu mới thấy font (ô font ghi "CHƯA cài" nếu thiếu).

GoChu v1.3.0 (2026-12-21): [Phúc] 'font chữ đặt lên mặt phẳng xiên' (ảnh hộp thoại Gõ chữ). Ô onface (mặc định bật): Placer lấy mặt từ InputPoint#face, khung = Transformation.axes(x ngang trên mặt, y dốc theo mặt, z pháp tuyến hướng người xem). Bộ v1.41.0. CHƯA chạy trên SketchUp thật.
