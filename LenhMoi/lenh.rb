# encoding: utf-8
# LENH: Cắt phần nước trên bản đồ Đề 5 (để D5 đặt mặt biển)
# Cắt bỏ phần NƯỚC trên bản đồ vệ tinh (nhóm BanDo_VeTinh) để D5 đặt mặt biển vào chỗ trống.
# Chạy: tool "Chạy file .rb", hoặc Ruby Console: load 'đường/dẫn/cat_nuoc_ban_do.rb'. Ctrl+Z để trả lại.
# Dùng lại vật liệu đã có trong file nên không cần ảnh .jpg. Đơn vị mét, cùng gốc với dat_ban_do.rb.
# shortcut: đường bờ tô tay theo ảnh (sai cỡ vài mét); chỉ cắt sông, biển, lạch cạnh khu đất, khe giữa biệt thự; ao nuôi trong đất liền giữ nguyên.
module PhucCatNuoc
  NAME = 'BanDo_VeTinh'
  X0, X1, Y0, Y1, Z = -1720.5, 1990.9, -1125.5, 1411.4, -0.3
  # mỗi mảnh đất: [viền ngoài, lỗ 1, lỗ 2...]
  LAND = [
    [[[1990.3, -878.9], [1955.7, -902.3], [1920.4, -1053.9], [1989.7, -1083.2]]],
    [[[882.2, 758.4], [837.5, 777.2], [792.9, 772.5], [758.3, 749.6], [733.6, 705.5], [722.4, 660.9], [734.2, 612.7], [757.7, 601.0], [827.6, 647.4], [864.0, 683.8], [886.9, 718.5]]],
    [[[1615.1, 1411.4], [1626.8, 1329.2], [1662.0, 1270.5], [1756.0, 1223.5], [1884.6, 1211.7], [1908.7, 1153.0], [1990.3, 1117.8], [1990.3, 1411.4]]],
    [[[-1720.5, 1411.4], [-1720.5, -1125.5], [-417.4, -1125.5], [-405.7, -1089.7], [-382.8, -1043.9], [-312.9, -950.5], [-147.3, -784.9], [-123.8, -715.0], [-119.1, -654.5], [-99.7, -579.9], [-48.0, -579.9], [8.4, -645.7], [61.8, -692.7], [68.8, -695.6], [155.2, -702.1], [379.5, -699.7], [489.9, -702.1], [593.3, -690.4], [628.5, -643.4], [688.4, -636.3], [745.9, -648.1], [806.4, -679.2], [920.9, -706.8], [1395.4, -723.2], [1332.6, -655.7], [1275.0, -621.6], [1226.9, -585.2], [1204.0, -515.9], [1161.7, -444.9], [1109.4, -392.6], [1037.8, -355.0], [970.3, -339.2], [898.0, -326.8], [922.1, -279.3], [985.5, -259.9], [996.7, -221.1], [949.7, -138.9], [945.0, -21.5], [910.4, 36.7], [862.8, 96.0], [874.5, 135.9], [1683.8, 125.9], [1685.5, 95.4], [1720.2, 26.1], [1777.7, -43.2], [1850.0, -56.7], [1895.8, -90.8], [1943.9, -209.4], [1990.3, -232.9], [1990.3, 478.9], [1918.7, 483.6], [1800.0, 466.5], [1661.5, 453.0], [1579.8, 413.1], [1539.9, 366.1], [1568.7, 330.3], [1626.8, 295.6], [1650.3, 236.3], [1685.5, 161.7], [1875.8, 147.6], [882.2, 168.2], [881.6, 204.0], [869.8, 336.7], [877.5, 365.5], [838.7, 365.5], [769.4, 377.3], [698.4, 413.1], [670.2, 473.6], [679.6, 542.3], [711.3, 578.1], [770.0, 554.6], [862.8, 596.9], [933.9, 601.6], [953.2, 635.6], [972.6, 704.9], [945.6, 682.6], [923.3, 648.6], [891.6, 612.2], [817.0, 576.9], [773.5, 574.6], [745.9, 584.0], [710.1, 612.7], [680.2, 703.8], [674.9, 741.9], [697.8, 781.3], [723.6, 807.1], [745.9, 824.7], [804.7, 796.6], [839.3, 806.0], [862.8, 796.6], [891.0, 796.6], [905.7, 825.3], [920.3, 867.0], [944.4, 952.2], [960.9, 975.7], [981.4, 1018.5], [1002.6, 1046.1], [1076.0, 1119.5], [1103.0, 1150.7], [1132.3, 1194.7], [1215.1, 1265.8], [1219.8, 1306.3], [1191.7, 1364.4], [1132.9, 1411.4]]]
  ]

  def self.pt(x, y)
    Geom::Point3d.new(x.m, y.m, Z.m)
  end

  def self.run
    model = Sketchup.active_model
    old = model.entities.grep(Sketchup::Group).find { |g| g.name == NAME }
    mat = model.materials[NAME]
    return UI.messagebox('Chưa thấy bản đồ. Chạy dat_ban_do.rb trước.') unless old && mat && mat.texture

    model.start_operation('Cắt nước khỏi bản đồ', true)
    group = model.entities.add_group
    ents = group.entities
    LAND.each do |outer, *holes|
      face = ents.add_face(outer.map { |x, y| pt(x, y) })
      holes.each { |h| ents.add_face(h.map { |x, y| pt(x, y) }).erase! }
    end
    uv = [[X0, Y0, 0, 0], [X1, Y0, 1, 0], [X1, Y1, 1, 1]].flat_map { |x, y, u, v| [pt(x, y), Geom::Point3d.new(u, v, 0)] }
    faces = ents.grep(Sketchup::Face)
    faces.each do |f|
      f.reverse! if f.normal.z < 0
      f.position_material(mat, uv, true)
      f.edges.each { |e| e.hidden = true }
    end
    area = faces.sum(&:area) * 0.00064516 / 10_000 # inch vuông -> ha
    group.transformation = old.transformation
    group.layer = old.layer
    old.locked = false
    old.erase!
    group.name = NAME
    group.locked = true
    model.commit_operation

    # phép tự kiểm: diện tích đất còn lại phải đúng như tính
    UI.messagebox((area - 657.6).abs < 8 ? "Xong: đã cắt nước, còn #{area.round} ha đất." : "Kiểm lại: còn #{area.round} ha, dự tính 658 ha. Sai thì bấm Ctrl+Z.")
  end
end
PhucCatNuoc.run
