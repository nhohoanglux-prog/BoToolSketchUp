# encoding: UTF-8
# Đặt BAO CÁT vào chân xiên của các khung chuẩn, như ảnh ref (bao nằm trên thanh sàn, sát mép ngoài chân, bao trên tựa vào chân).
# KHÔNG cần chọn gì: tự tìm mọi phương án có nhóm "He chong chuan" (do khung_chuan.rb tạo), chép mỗi phương án thành bản MỚI kế bên
# (không đè), trong bản mới ẩn bao cát cũ (không xoá) rồi đặt bao theo từng chân. Phương án gốc không đổi.
# Mỗi lần chạy tự xoá các bản do chính script này tạo (attribute PhucBaoCat). Cả lần chạy là MỘT bước Ctrl+Z.
# Số bao mỗi chân (SUY LUẬN từ ảnh ref, đếm lại chưa chắc): lần lượt 3, 2, 1 rồi lặp lại; bao 1 + 2 nằm trên thanh sàn,
# bao 3 chồng lên và tựa vào chân. Kích thước bao = bao cát cũ trong phương án (giữ cỡ), không có thì 22% chiều cao khung.
# Bao dùng lại mẫu (definition) của bao cát sẵn có (Component_35 / "Bao cat that"); không có mẫu thì vẽ bao 8 cạnh đơn giản.
# shortcut: chân xiên nhận là thanh có chênh cao lớn nhất trong khung; mặt sàn ước = đáy khung - 0,05 x hệ số;
# bao ở khung ngoài cùng có thể hẫng 1 nửa vì thanh sàn chỉ chạy giữa các khung.
module PhucBaoCat
  TAG = 'PhucBaoCat'.freeze
  PATTERN = [3, 2, 1].freeze
  # (out, side, level, tilt) theo đơn vị: out = nửa bề rộng bao, side = bề dài bao L, level = số bao dưới
  SPOTS = [[1.0, 0.0, 0, 0.0], [1.0, 0.62, 0, 0.0], [1.05, 0.30, 1, -0.18]].freeze

  def self.spots(n)
    SPOTS.first([[n, 1].max, 3].min)
  end

  def self.tu_kiem
    raise 'spots 3' unless spots(3).size == 3 && spots(1).size == 1 && spots(2).size == 2
    raise 'cycle' unless (0..5).map { |i| PATTERN[i % 3] } == [3, 2, 1, 3, 2, 1]
    true
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.bag?(e)
    return false unless group?(e) && !e.hidden?
    n = e.name.to_s
    return false if n == 'He chong chuan' || n == 'Bao cat len khung'
    n == 'Bao cat that' || n.start_with?('Bao cat') || e.definition.name.to_s.start_with?('Component_35') ||
      (e.material && e.material.name.to_s.start_with?('Bao cat'))
  end

  # có hệ khung chuẩn bên trong (đệ quy vài tầng)
  def self.has_chuan?(e, depth = 5)
    return false if depth < 0 || !group?(e) || e.hidden?
    return true if e.name.to_s == 'He chong chuan'
    e.definition.entities.any? { |c| has_chuan?(c, depth - 1) }
  end

  def self.has_bag?(e, depth = 5)
    return false if depth < 0 || !group?(e) || e.hidden?
    return true if bag?(e)
    return false if e.name.to_s == 'He chong chuan'
    e.definition.entities.any? { |c| has_bag?(c, depth - 1) }
  end

  # tìm mọi "He chong chuan" đang hiện, trả về [[nhóm, phép biến đổi cha]] theo toạ độ cục bộ của bản chép
  def self.find_chuan(ents, tr, out, depth = 5)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      if c.name.to_s == 'He chong chuan'
        out << [c, tr]
      else
        find_chuan(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # tìm bao cát cũ: [nhóm, phép biến đổi] để lấy mẫu + cỡ
  def self.find_bags(ents, tr, out, depth = 5)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        out << [c, tr]
      else
        find_bags(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # ẩn bao cũ (không xoá), tách riêng từng nấc để không ảnh hưởng phương án gốc
  def self.hide_bags(e)
    e.make_unique
    e.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end
  end

  def self.verts(g, tr)
    pts = []
    g.definition.entities.grep(Sketchup::Face).each { |f| f.vertices.each { |v| pts << (tr * g.transformation) * v.position } }
    pts.uniq
  end

  # chân xiên của một khung: thanh có chênh cao lớn nhất; trả về {foot, top, n, s, f, floor}
  def self.leg_of(frame, tr)
    w = tr * frame.transformation
    best = nil
    allz = []
    frame.definition.entities.each do |b|
      next unless group?(b) && !b.hidden?
      vs = verts(b, w)
      next if vs.size < 4
      zs = vs.map(&:z)
      allz.concat(zs)
      span = zs.max - zs.min
      best = [span, vs] if best.nil? || span > best[0]
    end
    return nil unless best && best[0] > 0.1.m
    vs = best[1]
    zmin = vs.map(&:z).min
    zmax = vs.map(&:z).max
    lo = vs.select { |p| p.z < zmin + 0.01.m }
    hi = vs.select { |p| p.z > zmax - 0.01.m }
    foot = Geom::Point3d.new(lo.sum(&:x) / lo.size, lo.sum(&:y) / lo.size, zmin)
    top = Geom::Point3d.new(hi.sum(&:x) / hi.size, hi.sum(&:y) / hi.size, zmax)
    d = Geom::Vector3d.new(foot.x - top.x, foot.y - top.y, 0)
    return nil if d.length < 0.05.m
    n = d.normalize
    f = best[0] / 3.52 # chân xiên cao 3,52 khi hệ số = 1 (cao khung 4,19)
    { foot: foot, top: top, n: n, s: Geom::Vector3d.new(-n.y, n.x, 0), f: f, floor: allz.min - 0.05 * f }
  end

  # bao tự vẽ (khi chưa có mẫu): khối 8 cạnh, đáy to, miệng túm
  def self.draw_bag(ents, r, mat)
    ring = lambda do |rad, z|
      (0...8).map { |i| Geom::Point3d.new(rad * Math.cos(i * Math::PI / 4), rad * Math.sin(i * Math::PI / 4), z) }
    end
    rings = [ring.call(r * 0.8, 0), ring.call(r, r * 0.6), ring.call(r * 0.35, r * 1.8), ring.call(r * 0.5, r * 2.1)]
    g = ents.add_group
    g.entities.add_face(rings[0])
    g.entities.add_face(rings[-1])
    rings.each_cons(2) { |a, b| 8.times { |i| g.entities.add_face(a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]) } }
    g.material = mat
    g
  end

  def self.put_bag(ents, sample, len, at, yaw, tilt_axis, tilt, zbottom, mat)
    if sample
      box = sample.bounds
      k = len / [box.width, box.height, box.depth].max.to_f
      c = box.center
      t = Geom::Transformation.translation([at.x, at.y, at.z]) *
          Geom::Transformation.rotation([0, 0, 0], Geom::Vector3d.new(0, 0, 1), yaw) *
          Geom::Transformation.scaling(k) *
          Geom::Transformation.translation([-c.x, -c.y, -box.min.z])
      one = ents.add_instance(sample, t)
    else
      one = draw_bag(ents, len * 0.3, mat)
      one.transform!(Geom::Transformation.translation([at.x, at.y, at.z]) *
                     Geom::Transformation.rotation([0, 0, 0], Geom::Vector3d.new(0, 0, 1), yaw))
    end
    one.name = 'Bao cat tren khung'
    one.transform!(Geom::Transformation.rotation(at, tilt_axis, tilt)) if tilt.abs > 1e-6
    one.transform!(Geom::Transformation.translation([0, 0, zbottom - one.bounds.min.z]))
    one
  end

  def self.build(model, src, rnd)
    # bản chép kế bên (cùng toạ độ, dịch ngang theo hàng, không đè nhóm nào đang hiện)
    b = src.bounds
    dx = b.width * 1.15
    60.times do
      hit = model.entities.any? do |e|
        next false unless group?(e) && !e.hidden? && !e.equal?(src)
        eb = e.bounds
        eb.max.x > b.min.x + dx && eb.min.x < b.max.x + dx && eb.max.y > b.min.y && eb.min.y < b.max.y
      end
      break unless hit
      dx += b.width * 1.15
    end
    copy = model.entities.add_instance(src.definition, Geom::Transformation.translation([dx, 0, 0]) * src.transformation)
    copy.make_unique
    copy.set_attribute(TAG, 'ban', true)
    copy.name = "#{src.name.to_s.empty? ? 'Phuong an' : src.name} + bao cat"
    decorate(model, copy, rnd)
  end

  # đặt bao cát lên mọi khung chuẩn trong bản chép `copy` (copy phải là group riêng, đã make_unique)
  def self.decorate(model, copy, rnd)
    chuan = []
    find_chuan(copy.definition.entities, Geom::Transformation.new, chuan)
    legs = []
    chuan.each do |inst, tr|
      w = tr * inst.transformation
      frames = inst.definition.entities.select { |c| group?(c) && !c.hidden? && c.name.to_s =~ /\AChong \d+\z/ }
      frames.sort_by { |c| c.name.to_s[/\d+/].to_i }.each do |fr|
        l = leg_of(fr, w)
        legs << l if l
      end
    end
    return "#{copy.name}: không tìm được chân xiên" if legs.empty?

    # cỡ + mẫu bao cũ
    olds = []
    find_bags(copy.definition.entities, Geom::Transformation.new, olds)
    sample = nil
    len = nil
    unless olds.empty?
      c, tr = olds.first
      sample = c.definition
      w = tr * c.transformation
      d = sample.bounds
      len = [d.width * w.xscale, d.height * w.yscale, d.depth * w.zscale].max
    end
    # ẩn bao cũ trong bản chép (không xoá)
    copy.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end

    mat = model.materials['Bao cat'] || model.materials.add('Bao cat').tap { |m| m.color = Sketchup::Color.new(158, 140, 112) }
    bg = copy.definition.entities.add_group
    bg.name = 'Bao cat len khung'
    legs.each_with_index do |l, i|
      f = l[:f]
      lb = len || 0.22 * 4.19 * f
      lb = [[lb, 0.15 * 4.19 * f].max, 0.3 * 4.19 * f].min # giữ cỡ hợp lý so với khung
      hw = 0.22 * lb # nửa bề rộng bao theo hướng ra ngoài
      rail_top = l[:floor] + 0.24 * f
      spots(PATTERN[i % PATTERN.size]).each do |o, sd, level, tilt|
        out = (0.02 * f) + hw * o
        at = Geom::Point3d.new(l[:foot].x + l[:n].x * out + l[:s].x * sd * lb,
                               l[:foot].y + l[:n].y * out + l[:s].y * sd * lb, rail_top)
        yaw = Math.atan2(l[:s].y, l[:s].x) + rnd.rand(-0.15..0.15)
        yaw -= Math::PI / 2 if sample && sample.bounds.width < sample.bounds.height
        zb = rail_top + (level > 0 ? 0.30 * lb * level : 0.0)
        one = put_bag(bg.entities, sample, lb, at, yaw, l[:s], tilt, zb, mat)
      end
    end
    "#{copy.name}: #{legs.size} chân, #{bg.entities.size} bao"
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    srcs = model.entities.to_a.select { |e| group?(e) && !e.hidden? && !e.get_attribute(TAG, 'ban') && has_chuan?(e) }
    return UI.messagebox('Không thấy phương án nào có hệ khung chuẩn (nhóm "He chong chuan"). Không cần chọn gì: chạy "Phương án mới kế bên: ... khung chuẩn" trước rồi chạy lại.') if srcs.empty?
    model.start_operation('Bao cat len khung', true)
    begin
      model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
      rnd = Random.new(7)
      kq = srcs.map { |s| build(model, s, rnd) }
      model.commit_operation
    rescue StandardError => err
      model.abort_operation
      return UI.messagebox("Lỗi: #{err.message}\n#{err.backtrace.first(3).join("\n")}\nChụp gửi Claude.")
    end
    model.selection.clear
    UI.messagebox("Đã đặt bao cát lên khung ở bản mới kế bên (tự tìm, không cần chọn).\n#{kq.join("\n")}\nPhương án gốc không đổi, bao cát cũ trong bản mới chỉ bị ẩn. Chạy lại sẽ thay các bản này. Chưa vừa ý thì Ctrl+Z.")
  end
end

if defined?(Sketchup)
  PhucBaoCat.start
else
  puts PhucBaoCat.tu_kiem ? 'tự kiểm OK' : 'tự kiểm LỖI'
end
