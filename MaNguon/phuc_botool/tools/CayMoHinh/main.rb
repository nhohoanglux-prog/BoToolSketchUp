# encoding: UTF-8
# @name: Cây mô hình (tán đĩa, cành khô)
# @group: Mô hình
# @desc: Cây sa bàn đúng tỷ lệ, tán không chạm nhau, 3 cỡ làm được thật; thay cây cũ, rải cây, bảng đếm vật liệu.
# @version: 1.2.0
# @date: 2026-12-09
# @icon: layers
# @module: PhucBoTool::CayMoHinh
require 'json'
load File.expand_path('../../tach_rieng.rb', __dir__)

module PhucBoTool
  module CayMoHinh
    # tông màu: đĩa 3 sắc [màu, độ đục] và màu thân/cành
    TONG = {
      'xanh' => { ten: 'Xanh non', than: [62, 56, 38], 'non' => [[148, 190, 72], 0.85], 'nhat' => [[186, 212, 142], 0.55], 'lam' => [[188, 210, 205], 0.45] },
      'dam' => { ten: 'Xanh đậm', than: [48, 40, 28], 'non' => [[84, 112, 52], 0.92], 'nhat' => [[118, 138, 80], 0.8], 'lam' => [[92, 122, 108], 0.75] },
      'trangnhat' => { ten: 'Trắng nhạt', than: [150, 140, 118], 'non' => [[222, 232, 206], 0.75], 'nhat' => [[236, 240, 228], 0.6], 'lam' => [[224, 236, 234], 0.55] },
      'trang' => { ten: 'Trắng hoàn toàn', than: [240, 240, 236], 'non' => [[255, 255, 255], 0.9], 'nhat' => [[248, 248, 244], 0.7], 'lam' => [[244, 246, 248], 0.55] }
    }.freeze unless defined?(TONG)
    TEN_LOAI = { 'non' => 'Đĩa sắc 1', 'nhat' => 'Đĩa sắc 2', 'lam' => 'Đĩa sắc 3', 'kho' => 'Cành khô' }.freeze unless defined?(TEN_LOAI)
    TOI_DA = 3000 unless defined?(TOI_DA)
    PHONG = 100.0 unless defined?(PHONG) # dựng to 100 lần rồi thu lại để không mất mặt nhỏ
    # thân cong, theo tỷ lệ chiều cao = 1; điểm cuối là chỗ dán dưới tâm tán
    THAN_CONG = [
      [[0, 0, 0], [0.07, 0.02, 0.38], [0.01, 0.06, 0.68], [0.10, 0.04, 1.0]],
      [[0, 0, 0], [-0.08, 0.01, 0.34], [0.02, -0.04, 0.65], [-0.09, -0.06, 1.0]],
      [[0, 0, 0], [0.02, -0.07, 0.42], [0.09, -0.01, 0.70], [0.05, 0.10, 1.0]]
    ].freeze unless defined?(THAN_CONG)

    def self.mm(v)
      v / 25.4
    end

    # 3 cỡ cây, đơn vị mm trong file (chẵn 0,5 mm để cắt được)
    def self.cac_co(p)
      k = 1000.0 / p['n'].to_f
      [0.7, 1.0, 1.3].map do |h|
        { dk: ((p['tan'].to_f * h * k) * 2).round / 2.0, cao: ((p['cao'].to_f * h * k) * 2).round / 2.0 }
      end
    end

    # hình dạng một cây (mm): đường thân, tâm vùng chiếm chỗ (tx, ty), bán kính r
    def self.hinh(kieu, co, so)
      h = co[:cao]
      if kieu == 'kho'
        cao = h * 0.7
        duong = THAN_CONG[so].map { |x, y, z| [x * co[:dk] * 2.2, y * co[:dk] * 2.2, z * cao] }
        xs = duong.map { |q| q[0] }
        ys = duong.map { |q| q[1] }
        tx = (xs.min + xs.max) / 2.0
        ty = (ys.min + ys.max) / 2.0
        r = duong.map { |q| Math.hypot(q[0] - tx, q[1] - ty) }.max
      else
        duong = THAN_CONG[so].map { |x, y, z| [x * co[:dk], y * co[:dk], z * h] }
        tx, ty = duong.last[0], duong.last[1]
        r = co[:dk] / 2.0
      end
      dai = duong.each_cons(2).sum { |a, b| Math.sqrt((0..2).sum { |i| (a[i] - b[i])**2 }) }
      { duong: duong, tx: tx, ty: ty, r: r, dai: dai }
    end

    def self.cham?(x, y, r, ds, khe)
      ds.any? { |ox, oy, or_| Math.hypot(x - ox, y - oy) < r + or_ + khe }
    end

    def self.pt(a)
      Geom::Point3d.new(mm(a[0] * PHONG), mm(a[1] * PHONG), mm(a[2] * PHONG))
    end

    def self.vat_lieu(model, ten, rgb, alpha)
      m = model.materials[ten]
      return m if m
      m = model.materials.add(ten)
      m.color = Sketchup::Color.new(*rgb)
      m.alpha = alpha
      m
    end

    # một đoạn thân: lăng trụ vuông từ a tới b
    def self.doan(ents, a, b, r, mat)
      dir = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
      u = [-dir[1], dir[0], 0.0]
      len = Math.hypot(u[0], u[1])
      u = len < 1e-6 ? [1.0, 0.0, 0.0] : u.map { |x| x / len }
      v = [dir[1] * u[2] - dir[2] * u[1], dir[2] * u[0] - dir[0] * u[2], dir[0] * u[1] - dir[1] * u[0]]
      lv = Math.sqrt(v.sum { |x| x * x })
      v = v.map { |x| x / lv }
      goc = [[1, 1], [-1, 1], [-1, -1], [1, -1]]
      vong = ->(q) { goc.map { |s, t| pt([0, 1, 2].map { |i| q[i] + r * (s * u[i] + t * v[i]) }) } }
      p0 = vong.call(a)
      p1 = vong.call(b)
      4.times do |i|
        j = (i + 1) % 4
        f = ents.add_face(p0[i], p0[j], p1[j], p1[i])
        f.material = mat if f
      end
    end

    def self.dinh_nghia(model, kieu, co, so, than_mm, tong)
      tong = 'xanh' unless TONG[tong]
      ten = "PhucCay_#{kieu}_#{tong}_D#{co[:dk]}_H#{co[:cao]}_T#{than_mm}_#{so}"
      d = model.definitions[ten]
      return d if d && d.entities.length > 0
      d = model.definitions.add(ten)
      h = hinh(kieu, co, so)
      than = vat_lieu(model, "PhucCay thân #{TONG[tong][:ten]}", TONG[tong][:than], 1.0)
      h[:duong].each_cons(2) { |a, b| doan(d.entities, a, b, than_mm / 2.0, than) }
      if kieu != 'kho'
        mau = vat_lieu(model, "PhucCay lá #{TONG[tong][:ten]} #{kieu}", *TONG[tong][kieu])
        tam = h[:duong].last
        vien = d.entities.add_circle(pt([tam[0], tam[1], tam[2] + than_mm / 2.0]), Geom::Vector3d.new(0, 0, 1), mm(co[:dk] / 2.0 * PHONG), 28)
        f = d.entities.add_face(vien)
        if f
          f.material = mau
          f.back_material = mau
        end
      end
      { 'kieu' => kieu, 'tong' => tong, 'so' => so, 'dk' => co[:dk], 'cao' => co[:cao], 'dai' => h[:dai].round(1), 'than' => than_mm,
        'tx' => h[:tx], 'ty' => h[:ty], 'r' => h[:r] }.each { |k, v| d.set_attribute('PhucCay', k, v) }
      d
    end

    def self.lop(model)
      model.layers['Cây mô hình'] || model.layers.add('Cây mô hình')
    end

    # vùng chiếm chỗ [x, y, r] (inch) của các cây mô hình đã có trong một nơi
    def self.da_co(ents)
      ents.grep(Sketchup::ComponentInstance).reject(&:hidden?).map do |i|
        d = i.definition
        tx = d.get_attribute('PhucCay', 'tx')
        next unless tx
        c = Geom::Point3d.new(mm(tx * PHONG), mm(d.get_attribute('PhucCay', 'ty') * PHONG), 0).transform(i.transformation)
        [c.x, c.y, mm(d.get_attribute('PhucCay', 'r'))]
      end.compact
    end

    # thử đặt 1 cây tại điểm gốc; trả về instance hoặc nil nếu không đủ chỗ
    def self.thu_dat(model, ents, diem, p, rnd, ds, trong_mat = nil)
      kieu = rnd.rand * 100 < p['kho'].to_f ? 'kho' : %w[non non nhat lam][rnd.rand(4)]
      co = cac_co(p)
      so = rnd.rand(3)
      goc = rnd.rand * 2 * Math::PI
      khe = mm(p['khe'].to_f)
      bat_dau = rnd.rand(3)
      bat_dau.downto(0) do |i| # không vừa thì thử cỡ nhỏ hơn
        h = hinh(kieu, co[i], so)
        x = diem.x + mm(h[:tx] * Math.cos(goc) - h[:ty] * Math.sin(goc))
        y = diem.y + mm(h[:tx] * Math.sin(goc) + h[:ty] * Math.cos(goc))
        r = mm(h[:r])
        next if cham?(x, y, r, ds, khe)
        next if trong_mat && !gon_trong?(trong_mat, x, y, r)
        d = dinh_nghia(model, kieu, co[i], so, p['than'].to_f, p['tong'])
        t = Geom::Transformation.translation(diem) *
            Geom::Transformation.rotation(ORIGIN, Geom::Vector3d.new(0, 0, 1), goc) *
            Geom::Transformation.scaling(1.0 / PHONG)
        inst = ents.add_instance(d, t)
        inst.layer = lop(model)
        ds << [x, y, r]
        return inst
      end
      nil
    end

    def self.gon_trong?(f, x, y, r)
      12.times.all? do |k|
        a = k * Math::PI / 6
        q = Geom::Point3d.new(x + r * Math.cos(a), y + r * Math.sin(a), f.bounds.center.z).project_to_plane(f.plane)
        [Sketchup::Face::PointInside, Sketchup::Face::PointOnEdge].include?(f.classify_point(q))
      end
    end

    def self.sai(p)
      return 'Nhập tỷ lệ 1/N (file vẽ đúng cỡ thật thì ghi 1).' unless p['n'].to_f >= 1
      return 'Đường kính tán, chiều cao, thân phải lớn hơn 0.' unless %w[tan cao than].all? { |k| p[k].to_f > 0 }
      return 'Tán trong file nhỏ hơn 1,5 mm, không làm được. Kiểm lại tỷ lệ.' if cac_co(p)[0][:dk] < 1.5
      nil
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
      return bao(sai(p)) if sai(p)
      ds = cay_cu(model, p['giong'])
      return bao('Hãy chọn cây cũ trước (chọn 1 cây mẫu, hoặc chọn nhiều cây).') if ds.empty?
      return bao("Có #{ds.size} cây, quá #{TOI_DA}. Hãy chọn ít lại.") if ds.size > TOI_DA
      return unless UI.messagebox("Thay #{ds.size} vật đang là \"cây\"?\nCây cũ chỉ bị ẨN, không xoá.", MB_YESNO) == IDYES
      rnd = Random.new
      thao_tac(model, 'Thay cây mô hình') do
        cho = {}
        moi = 0
        ds.each do |cu|
          noi = cu.parent.entities
          cho[cu.parent] ||= da_co(noi)
          bb = cu.bounds
          goc = Geom::Point3d.new(bb.center.x, bb.center.y, bb.min.z)
          next unless thu_dat(model, noi, goc, p, rnd, cho[cu.parent])
          cu.set_attribute('PhucCay', 'an', true)
          cu.hidden = true
          moi += 1
        end
        model.selection.clear
        con = ds.size - moi
        "Đã thay #{moi} cây." + (con > 0 ? " #{con} cây quá sát cây khác nên GIỮ NGUYÊN cây cũ." : '')
      end
    end

    def self.rai(p)
      model = Sketchup.active_model
      return bao(sai(p)) if sai(p)
      mat = model.selection.grep(Sketchup::Face)
      return bao('Hãy chọn mặt cỏ cần rải (đang mở group chứa mặt đó).') if mat.empty?
      n = p['so'].to_i
      return bao("Số cây phải từ 1 đến #{TOI_DA}.") if n < 1 || n > TOI_DA
      rnd = Random.new
      dt = mat.map(&:area)
      thao_tac(model, 'Rải cây mô hình') do
        ds = da_co(model.active_entities)
        dem = 0
        lan = 0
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
          dem += 1 if thu_dat(model, model.active_entities, q, p, rnd, ds, p['trong'] ? f : nil)
        end
        "Đã rải #{dem} cây, không cây nào chạm nhau." + (dem < n ? ' Mặt hết chỗ cho số còn lại.' : '')
      end
    end

    def self.co_cay?(d)
      return false if d.get_attribute('PhucCay', 'kieu')
      d.entities.any? do |e|
        (e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)) &&
          (e.definition.get_attribute('PhucCay', 'kieu') || co_cay?(e.definition))
      end
    end

    def self.doi_trong(model, ds, tong, xong)
      ds.each do |e|
        next unless e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
        d = e.definition
        kieu = d.get_attribute('PhucCay', 'kieu')
        if kieu
          so = d.get_attribute('PhucCay', 'so') || d.name[/_(\d)(#\d+)?\z/, 1].to_i
          co = { dk: d.get_attribute('PhucCay', 'dk'), cao: d.get_attribute('PhucCay', 'cao') }
          e.definition = dinh_nghia(model, kieu, co, so, d.get_attribute('PhucCay', 'than'), tong)
          xong[0] += 1
        elsif !xong[1][d]
          xong[1][d] = true
          doi_trong(model, d.entities.to_a, tong, xong)
        end
      end
      xong[0]
    end

    # đổi tông cây đã đặt: vùng đang chọn, không chọn gì thì cả file
    def self.doi_mau(p)
      model = Sketchup.active_model
      chon = model.selection.to_a
      thao_tac(model, 'Đổi tông màu cây') do
        PhucBoTool::TachRieng.run(chon, ->(d) { co_cay?(d) }) unless chon.empty?
        n = doi_trong(model, chon.empty? ? model.entities.to_a : chon, p['tong'], [0, {}])
        n > 0 ? "Đã đổi #{n} cây sang tông #{TONG.fetch(p['tong'], TONG['xanh'])[:ten]}." : 'Không thấy cây mô hình nào để đổi.'
      end
    end

    def self.dem(ents, ra)
      ents.each do |e|
        next if e.hidden?
        next unless e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Group)
        d = e.definition
        k = d.get_attribute('PhucCay', 'kieu')
        if k
          ra[[k, d.get_attribute('PhucCay', 'tong') || 'xanh', d.get_attribute('PhucCay', 'dk'), d.get_attribute('PhucCay', 'cao'), d.get_attribute('PhucCay', 'dai'), d.get_attribute('PhucCay', 'than')]] += 1
        else
          dem(d.entities, ra)
        end
      end
      ra
    end

    def self.bang
      model = Sketchup.active_model
      nguon = model.selection.empty? ? model.entities : model.selection.to_a
      ra = dem(nguon, Hash.new(0))
      return bao('Chưa thấy cây mô hình nào.') if ra.empty?
      dong = ra.sort_by { |k, _| [k[1], k[0], k[2]] }.map do |(kieu, tong, dk, cao, dai, than), sl|
        ["#{TEN_LOAI[kieu]} (#{TONG[tong][:ten]})", kieu == 'kho' ? '' : dk, cao, dai, than, sl]
      end
      @dlg.execute_script("bang(#{dong.to_json}, #{(!model.selection.empty?).to_json})") if @dlg && @dlg.visible?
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
      @dlg = UI::HtmlDialog.new(dialog_title: 'Cây mô hình', preferences_key: 'PhucCayMoHinh2',
                                width: 400, height: 620, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('thay') { |_c, a| thay(JSON.parse(a)) }
      @dlg.add_action_callback('rai') { |_c, a| rai(JSON.parse(a)) }
      @dlg.add_action_callback('hien') { |_c, _a| hien_lai }
      @dlg.add_action_callback('bang') { |_c, _a| bang }
      @dlg.add_action_callback('doimau') { |_c, a| doi_mau(JSON.parse(a)) }
      @dlg.show
    end
  end
end
