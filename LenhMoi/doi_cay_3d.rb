# encoding: utf-8
# LENH: Đổi cây 2D thành cây 3D (chọn cây mẫu trước)
# Chọn 1 hoặc vài cây 3D mẫu (component) rồi chạy: mọi cây 2D tên CT_cay_... thành cây mẫu, giữ chỗ đứng và chiều cao. Ctrl+Z để trả lại.
# shortcut: chỉ nhận cây 2D do file chi tiết render dựng (tên bắt đầu CT_cay_); gốc cây mẫu lấy ở giữa đáy hộp bao.
module PhucDoiCay
  CU = /\ACT_cay_/i unless defined?(CU)

  def self.run
    model = Sketchup.active_model
    mau = model.selection.to_a.grep(Sketchup::ComponentInstance).map(&:definition).uniq
    mau.reject! { |d| d.name =~ CU }
    if mau.empty?
      UI.messagebox("Bạn chọn trước 1 cây 3D mẫu (component), rồi bấm Chạy lại.\n(Nếu cây mẫu đang là Group: chuột phải > Make Component.)")
      return
    end
    cay = model.definitions.to_a.select { |d| d.name =~ CU }.flat_map { |d| d.instances.to_a }
    if cay.empty?
      UI.messagebox('Không thấy cây 2D nào tên CT_cay_... trong file này. Bạn chụp bảng Components gửi Claude.')
      return
    end
    model.start_operation('Đổi cây 2D thành 3D', true)
    rnd = Random.new(7)
    so = 0
    cay.each_with_index do |c, i|
      Sketchup.status_text = "Đổi cây #{100 * i / cay.size}%" if i % 200 == 0
      moi = mau[rnd.rand(mau.size)]
      t = thay(c.transformation, c.definition.bounds, moi.bounds, rnd.rand * 2 * Math::PI)
      next unless t
      khoa = c.locked?
      c.locked = false if khoa
      c.definition = moi
      c.transformation = t
      c.locked = true if khoa
      so += 1
    end
    model.commit_operation
    Sketchup.status_text = ''
    UI.messagebox("Đã đổi #{so} cây sang 3D. Sync lại sang D5. Ctrl+Z để trả cây 2D.")
  rescue StandardError => e
    model.abort_operation
    UI.messagebox("Lỗi khi đổi cây: #{e.message}")
  end

  # phép đặt mới: cùng gốc, cùng chiều cao với cây cũ, xoay ngẫu nhiên
  def self.thay(t, cu, moi, goc)
    goc_cu = Geom::Point3d.new(0, 0, cu.min.z).transform(t)
    cao = Geom::Point3d.new(0, 0, cu.max.z).transform(t).z - goc_cu.z
    cao_moi = moi.max.z - moi.min.z
    return nil if cao <= 0 || cao_moi <= 0
    day = Geom::Point3d.new((moi.min.x + moi.max.x) / 2.0, (moi.min.y + moi.max.y) / 2.0, moi.min.z)
    Geom::Transformation.new(goc_cu) *
      Geom::Transformation.rotation(Geom::Point3d.new(0, 0, 0), Geom::Vector3d.new(0, 0, 1), goc) *
      Geom::Transformation.scaling(cao / cao_moi) *
      Geom::Transformation.translation(Geom::Vector3d.new(-day.x, -day.y, -day.z))
  end
end
PhucDoiCay.run
