# encoding: UTF-8
# @name: Cây mô hình (tán đĩa, cành khô)
# @group: Mô hình
# @desc: Thay cây đang chọn bằng cây kiểu sa bàn (đĩa xanh mỏng, cành cong), hoặc rải cây lên mặt đang chọn.
# @version: 1.0.0
# @date: 2026-12-09
# @icon: layers
# @module: PhucBoTool::CayMoHinh
require 'json'

module PhucBoTool
  module CayMoHinh
    MAU = { 'non' => [[148, 190, 72], 0.85], 'nhat' => [[186, 212, 142], 0.55], 'lam' => [[188, 210, 205], 0.45] }.freeze unless defined?(MAU)
    THAN = [62, 56, 38] unless defined?(THAN)
    TOI_DA = 3000 unless defined?(TOI_DA)
    # đường cành (mm, cây chuẩn có tán đường kính 1000)
    CANH = [
      [[0, 0, 0], [50, 15, 380], [20, 40, 650], [190, 60, 880]],
      [[0, 0, 0], [-70, 10, 330], [30, -30, 620], [-150, -90, 870]],
      [[0, 0, 0], [20, -60, 420], [110, -20, 660], [130, 140, 890]]
    ].freeze unless defined?(CANH)

    def self.mm(v)
      v / 25.4
    end

    def self.pt(a)
      Geom::Point3d.new(mm(a[0]), mm(a[1]), mm(a[2]))
    end

    def self.vat_lieu(model, ten, rgb, alpha)
      m = model.materials[ten]
      return m if m
      m = model.materials.add(ten)
      m.color = Sketchup::Color.new(*rgb)
      m.alpha = alpha
      m
    end

    # một đoạn cành: lăng trụ vuông mảnh từ a tới b
    def self.doan(ents, a, b, r, mat)
      dir = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
      u = [-dir[1], dir[0], 0.0]
      len = Math.sqrt(u[0]**2 + u[1]**2)
      u = len < 1e-6 ? [1.0, 0.0, 0.0] : u.map { |x| x / len }
      v = [dir[1] * u[2] - dir[2] * u[1], dir[2] * u[0] - dir[0] * u[2], dir[0] * u[1] - dir[1] * u[0]]
      lv = Math.sqrt(v.sum { |x| x * x })
      v = v.map { |x| x / lv }
      goc = [[1, 1], [-1, 1], [-1, -1], [1, -1]]
      vong = ->(p) { goc.map { |s, t| pt([0, 1, 2].map { |i| p[i] + r * (s * u[i] + t * v[i]) }) } }
      p0 = vong.call(a)
      p1 = vong.call(b)
      4.times do |i|
        j = (i + 1) % 4
        f = ents.add_face(p0[i], p0[j], p1[j], p1[i])
        f.material = mat if f
      end
    end

    # kiểu: 'non' | 'nhat' | 'lam' (tán đĩa) hoặc 'kho' (cành khô)
    def self.dinh_nghia(model, kieu, so)
      ten = "PhucCay_#{kieu}_#{so}"
      d = model.definitions[ten]
      return d if d && d.entities.length > 0
      d = model.definitions.add(ten)
      than = vat_lieu(model, 'PhucCay thân', THAN, 1.0)
      duong = CANH[so]
      if kieu == 'kho'
        duong = duong.map { |x, y, z| [x * 2.0, y * 2.0, z * 0.7] }
        duong.each_cons(2) { |a, b| doan(d.entities, a, b, 22, than) }
        k = duong[2]
        doan(d.entities, k, [k[0] - 160, k[1] + 150, k[2] + 170], 14, than)
      else
        mau = vat_lieu(model, "PhucCay lá #{kieu}", *MAU[kieu])
        duong.each_cons(2) { |a, b| doan(d.entities, a, b, 18, than) }
        z = 780 + so * 45
        canh = d.entities.add_circle(pt([0, 0, z]), Geom::Vector3d.new(0, 0, 1), mm(500), 28)
        f = d.entities.add_face(canh)
        if f
          f.reverse! if f.normal.z < 0
          f.material = mau
          f.back_material = mau
        end
      end
      d
    end

    def self.lop(model)
      model.layers['Cây mô hình'] || model.layers.add('Cây mô hình')
    end

    def self.dat_cay(model, ents, diem, duong_kinh, p, rnd)
      kho = rnd.rand * 100 < p['kho'].to_f
      kieu = kho ? 'kho' : %w[non non nhat lam][rnd.rand(4)]
      d = dinh_nghia(model, kieu, rnd.rand(3))
      s = mm(duong_kinh) / mm(1000) * (0.8 + rnd.rand * 0.4)
      t = Geom::Transformation.translation(diem) *
          Geom::Transformation.rotation(ORIGIN, Geom::Vector3d.new(0, 0, 1), rnd.rand * 2 * Math::PI) *
          Geom::Transformation.scaling(s)
      i = ents.add_instance(d, t)
      i.layer = lop(model)
      i
    end

    # các cây "giống" vật đang chọn (cùng component hoặc group sao chép)
    def self.cay_cu(model, giong)
      chon = model.selection.to_a.select { |e| e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group) }
      chon = chon.reject { |e| e.definition.name.start_with?('PhucCay_') }
      return chon unless giong
      chon.map(&:definition).uniq.flat_map(&:instances).reject(&:hidden?)
    end

    def self.thay(p)
      model = Sketchup.active_model
      ds = cay_cu(model, p['giong'])
      return bao('Hãy chọn cây cũ trước (chọn 1 cây mẫu, hoặc chọn nhiều cây).') if ds.empty?
      return bao("Có #{ds.size} cây, quá #{TOI_DA}. Hãy chọn ít lại.") if ds.size > TOI_DA
      hoi = "Thay #{ds.size} vật đang là \"cây\" bằng cây mô hình?\nCây cũ chỉ bị ẨN, không xoá."
      return unless UI.messagebox(hoi, MB_YESNO) == IDYES
      rnd = Random.new
      thao_tac(model, 'Thay cây mô hình') do
        ds.each do |cu|
          bb = cu.bounds
          dk = p['theocu'] ? [bb.width, bb.height].max * 25.4 : p['dk'].to_f
          goc = Geom::Point3d.new(bb.center.x, bb.center.y, bb.min.z)
          dat_cay(model, cu.parent.entities, goc, dk, p, rnd)
          cu.set_attribute('PhucCay', 'an', true)
          cu.hidden = true
        end
        model.selection.clear
        "Đã thay #{ds.size} cây. Cây cũ đang ẩn."
      end
    end

    def self.rai(p)
      model = Sketchup.active_model
      mat = model.selection.grep(Sketchup::Face)
      return bao('Hãy chọn mặt cỏ cần rải (đang mở group chứa mặt đó).') if mat.empty?
      n = p['so'].to_i
      return bao("Số cây phải từ 1 đến #{TOI_DA}.") if n < 1 || n > TOI_DA
      rnd = Random.new
      dt = mat.map(&:area)
      thao_tac(model, 'Rải cây mô hình') do
        dem = 0
        lan = 0
        cach = mm(p['dk'].to_f) * 0.55
        da = []
        while dem < n && lan < n * 40
          lan += 1
          x = rnd.rand * dt.sum
          k = 0
          while k < mat.size - 1 && x > dt[k]
            x -= dt[k]
            k += 1
          end
          f = mat[k]
          bb = f.bounds
          q = Geom::Point3d.new(bb.min.x + rnd.rand * bb.width, bb.min.y + rnd.rand * bb.height, bb.center.z)
          q = q.project_to_plane(f.plane)
          next unless f.classify_point(q) == Sketchup::Face::PointInside
          next if da.any? { |o| o.distance(q) < cach }
          da << q
          dat_cay(model, model.active_entities, q, p['dk'].to_f, p, rnd)
          dem += 1
        end
        "Đã rải #{dem} cây." + (dem < n ? ' Mặt hết chỗ, giảm số cây hoặc đường kính.' : '')
      end
    end

    def self.hien_lai
      model = Sketchup.active_model
      thao_tac(model, 'Hiện lại cây cũ') do
        n = 0
        model.definitions.each do |d|
          d.instances.each do |i|
            next unless i.get_attribute('PhucCay', 'an')
            i.hidden = false
            n += 1
          end
        end
        "Đã hiện lại #{n} cây cũ. Cây mới nằm ở tag \"Cây mô hình\", tắt tag để ẩn."
      end
    end

    def self.thao_tac(model, ten)
      model.start_operation(ten, true)
      chu = yield
      model.commit_operation
      bao(chu)
    rescue StandardError => e
      model.abort_operation
      bao("Lỗi, chưa đổi gì: #{e.message}")
    end

    def self.bao(chu)
      @dlg.execute_script("bao(#{chu.to_json})") if @dlg && @dlg.visible?
      Sketchup.status_text = chu
      nil
    end

    def self.show
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Cây mô hình', preferences_key: 'PhucCayMoHinh',
                                width: 340, height: 430, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('thay') { |_c, a| thay(JSON.parse(a)) }
      @dlg.add_action_callback('rai') { |_c, a| rai(JSON.parse(a)) }
      @dlg.add_action_callback('hien') { |_c, _a| hien_lai }
      @dlg.show
    end
  end
end
