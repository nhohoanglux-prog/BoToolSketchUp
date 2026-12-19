# encoding: UTF-8
# Đặt BAO CÁT vào chân xiên của các khung chuẩn, như ảnh ref (bao nằm trên thanh sàn, sát mép ngoài chân, bao trên tựa vào chân).
# KHÔNG cần chọn gì: tự tìm Component#49 (phương án Nho khoanh đỏ; không có thì nạp file Component_49.skp trong Tải về), chép thành bản MỚI kế bên
# (không đè), trong bản mới ẩn bao cát cũ (không xoá) rồi đặt bao theo từng chân. Phương án gốc không đổi.
# Mỗi lần chạy tự xoá các bản do chính script này tạo (attribute PhucBaoCat). Cả lần chạy là MỘT bước Ctrl+Z.
# Số bao mỗi chân (SUY LUẬN từ ảnh ref, đếm lại chưa chắc): lần lượt 3, 2, 1 rồi lặp lại; bao 1 + 2 nằm trên thanh sàn,
# bao 3 chồng lên và tựa vào chân. Kích thước bao = bao cát cũ trong phương án (giữ cỡ), không có thì 22% chiều cao khung.
# Bao dùng lại mẫu (definition) của bao cát sẵn có (Component_35 / "Bao cat that"); không có mẫu thì vẽ bao 8 cạnh đơn giản.
# shortcut: chân xiên nhận là thanh có chênh cao lớn nhất trong khung; mặt sàn ước = đáy khung - 0,05 x hệ số;
# bao ở khung ngoài cùng có thể hẫng 1 nửa vì thanh sàn chỉ chạy giữa các khung.
module PhucBaoCat
  TAG = 'PhucBaoCat'.freeze
  # thứ tự bao quanh một chân: giữa, bên phải, chồng lên (tựa chân), bên trái
  # (out = theo nửa bề rộng bao, side = theo chiều dài bao L, level = số bao dưới, tilt = nghiêng)
  SPOTS = [[1.0, 0.0, 0, 0.0], [1.0, 0.62, 0, 0.0], [1.05, 0.30, 1, -0.18], [1.0, -0.62, 0, 0.0]].freeze

  def self.spots(n)
    SPOTS.first([[n, 1].max, 4].min)
  end

  # chia N bao cho L chân, mỗi chân 1..4 bao
  def self.chia(n, l)
    return [] if l < 1
    base = n / l
    out = Array.new(l, base)
    (n % l).times { |i| out[i] += 1 }
    out.map { |c| [[c, 1].max, 4].min }
  end

  def self.tu_kiem
    raise 'spots' unless spots(3).size == 3 && spots(1).size == 1 && spots(9).size == 4
    raise 'chia' unless chia(7, 3) == [3, 2, 2] && chia(2, 3) == [1, 1, 1] && chia(20, 3) == [4, 4, 4]
    true
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.faces_of(e)
    e.definition.entities.grep(Sketchup::Face)
  end

  # vật liệu bao cát: ảnh vân "sandbag", hoặc tên _21 / zparty40 / Bao cat
  def self.sand_mat?(m)
    return false unless m
    n = m.name.to_s
    return true if n =~ /sandbag|zparty|\A_21\z|\ABao cat/i
    f = m.texture && m.texture.filename.to_s
    !!(f && f =~ /sandbag/i)
  end

  # "bao" = nhóm lá (có mặt trực tiếp) mang vật liệu bao cát, hoặc tên mẫu cũ
  def self.bag?(e)
    return false unless group?(e) && !e.hidden?
    n = e.name.to_s
    return false if n == 'He chong chuan' || n == 'Bao cat len khung'
    return true if n == 'Bao cat that' || n.start_with?('Bao cat tren')
    fs = faces_of(e)
    return false if fs.size < 8
    return true if sand_mat?(e.material) || e.definition.name.to_s =~ /\AComponent[#_]35/
    fs.first(30).any? { |f| sand_mat?(f.material) || sand_mat?(f.back_material) }
  end

  def self.has_bag?(e, depth = 6)
    return false if depth < 0 || !group?(e) || e.hidden?
    return false if e.name.to_s == 'Bao cat len khung'
    return true if bag?(e)
    e.definition.entities.any? { |c| has_bag?(c, depth - 1) }
  end

  # mọi bao lá còn hiện: [[nhóm, phép biến đổi so với bản chép]]
  def self.find_bags(ents, tr, out, depth = 6)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        out << [c, tr]
      else
        find_bags(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # ẩn bao cũ (không xoá), tách riêng từng nấc để không ảnh hưởng bản gốc
  def self.hide_bags(e)
    e.make_unique
    e.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end
  end

  # thanh gỗ lá: nhóm có 5-40 mặt trực tiếp, không phải bao; trả [{vs: các đỉnh theo toạ độ bản chép, zs, ...}]
  def self.find_bars(ents, tr, out, depth = 8)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      w = tr * c.transformation
      fs = faces_of(c)
      if fs.size.between?(5, 40) && !bag?(c)
        vs = fs.flat_map { |f| f.vertices.map { |v| w * v.position } }.uniq
        zs = vs.map(&:z)
        out << { vs: vs, zmin: zs.min, zmax: zs.max, wood: fs.any? { |f| f.material && f.material.name.to_s =~ /go|wood/i } || (c.material && c.material.name.to_s =~ /go|wood/i) }
      end
      find_bars(c.definition.entities, w, out, depth - 1)
    end
  end

  # chân xiên = thanh nghiêng (cao chênh lớn, vươn ngang 0,2-1,2 lần chênh cao) dài nhất; không dựa vào tên nhóm
  def self.legs_of(bars)
    cands = bars.select do |b|
      span = b[:zmax] - b[:zmin]
      lo = b[:vs].select { |p| p.z < b[:zmin] + 0.01.m }
      hi = b[:vs].select { |p| p.z > b[:zmax] - 0.01.m }
      next false if span < 0.5.m || lo.empty? || hi.empty?
      foot = Geom::Point3d.new(lo.sum(&:x) / lo.size, lo.sum(&:y) / lo.size, b[:zmin])
      top = Geom::Point3d.new(hi.sum(&:x) / hi.size, hi.sum(&:y) / hi.size, b[:zmax])
      h = Math.hypot(foot.x - top.x, foot.y - top.y)
      next false unless h >= 0.2 * span && h <= 1.2 * span
      b[:foot] = foot
      b[:top] = top
      b[:h] = h
      true
    end
    return [] if cands.empty?
    wood = cands.select { |b| b[:wood] }
    cands = wood unless wood.empty?
    zmax = cands.map { |b| b[:zmax] - b[:zmin] }.max
    legs = cands.select { |b| b[:zmax] - b[:zmin] >= 0.8 * zmax }
    legs.map do |b|
      d = Geom::Vector3d.new(b[:foot].x - b[:top].x, b[:foot].y - b[:top].y, 0)
      n = d.normalize
      { foot: b[:foot], top: b[:top], n: n, s: Geom::Vector3d.new(-n.y, n.x, 0), span: zmax }
    end
  end

  # mặt đáy gần chân (sàn) và đỉnh thanh sàn gần chân nếu có
  def self.base_z(leg, bars)
    near = bars.select { |b| b[:vs].any? { |p| Math.hypot(p.x - leg[:foot].x, p.y - leg[:foot].y) < leg[:span] * 0.6 } }
    floor = near.map { |b| b[:zmin] }.min || leg[:foot].z
    rails = near.select do |b|
      (b[:zmax] - b[:zmin]) < 0.1 * leg[:span] && (b[:zmax] - floor) < 0.2 * leg[:span] &&
        b[:vs].any? { |p| Math.hypot(p.x - leg[:foot].x, p.y - leg[:foot].y) < leg[:span] * 0.2 }
    end
    rails.empty? ? floor : rails.map { |b| b[:zmax] }.max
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

  # chép src thành bản mới kế bên (không đè) rồi đặt bao lên các chân
  def self.build(model, src, rnd)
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
    copy.name = "#{src.name.to_s.empty? ? src.definition.name : src.name} + bao cat"
    decorate(model, copy, rnd)
  end

  # đặt bao cát lên mọi chân xiên trong bản chép `copy` (group riêng, đã make_unique)
  def self.decorate(model, copy, rnd)
    id = Geom::Transformation.new
    bars = []
    find_bars(copy.definition.entities, id, bars)
    legs = legs_of(bars)
    return "#{copy.name}: KHÔNG nhận ra chân xiên (#{bars.size} thanh gỗ lá). Chụp thông báo này gửi Claude." if legs.empty?
    legs.sort_by! { |l| [(l[:foot].x * l[:s].x + l[:foot].y * l[:s].y).round(2), l[:foot].z] }

    olds = []
    find_bags(copy.definition.entities, id, olds)
    sample = nil
    len = nil
    unless olds.empty?
      c, tr = olds.first
      sample = c.definition
      w = tr * c.transformation
      d = sample.bounds
      len = [d.width * w.xscale, d.height * w.yscale, d.depth * w.zscale].max
    end
    n_old = olds.size
    copy.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end

    mat = model.materials['Bao cat'] || model.materials.add('Bao cat').tap { |m| m.color = Sketchup::Color.new(158, 140, 112) }
    counts = n_old > 0 ? chia(n_old, legs.size) : legs.each_index.map { |i| [3, 2, 1][i % 3] }
    bg = copy.definition.entities.add_group
    bg.name = 'Bao cat len khung'
    legs.each_with_index do |l, i|
      lb = len || 0.26 * l[:span]
      lb = [[lb, 0.12 * l[:span]].max, 0.35 * l[:span]].min
      hw = 0.22 * lb
      zb0 = base_z(l, bars)
      spots(counts[i]).each do |o, sd, level, tilt|
        out = 0.02 * l[:span] + hw * o
        at = Geom::Point3d.new(l[:foot].x + l[:n].x * out + l[:s].x * sd * lb,
                               l[:foot].y + l[:n].y * out + l[:s].y * sd * lb, zb0)
        yaw = Math.atan2(l[:s].y, l[:s].x) + rnd.rand(-0.15..0.15)
        yaw -= Math::PI / 2 if sample && sample.bounds.width < sample.bounds.height
        zb = zb0 + (level > 0 ? 0.30 * lb * level : 0.0)
        put_bag(bg.entities, sample, lb, at, yaw, l[:s], tilt, zb, mat)
      end
    end
    "#{copy.name}: #{legs.size} chân, #{bg.entities.size} bao (bao cũ trong bản: #{n_old}, #{sample ? 'dùng mẫu có sẵn' : 'bao tự vẽ'})"
  end

  # --- tìm phương án cần xếp: không chọn gì ---
  def self.c49?(e)
    group?(e) && !e.hidden? && !e.get_attribute(TAG, 'ban') && e.definition.name.to_s =~ /\AComponent[#_ ]?49\b/
  end

  def self.find49(model)
    model.entities.to_a.select { |e| c49?(e) }
  end

  # nếu mô hình chưa có Component#49 thì nạp từ file Component_49.skp trong Tải về / Desktop / Documents
  def self.load49_file
    home = ENV['USERPROFILE'] || Dir.home
    %w[Downloads Desktop Documents].any? { |d| !Dir.glob(File.join(home, d, 'Component[#_]49*.skp')).empty? }
  end

  def self.load49(model)
    home = ENV['USERPROFILE'] || Dir.home
    dirs = %w[Downloads Desktop Documents].map { |d| File.join(home, d) }
    files = dirs.flat_map { |d| Dir.glob(File.join(d, 'Component[#_]49*.skp')) }.sort_by { |f| File.mtime(f) }
    return nil if files.empty?
    df = model.definitions.load(files.last)
    return nil unless df
    b = Geom::BoundingBox.new
    model.entities.each { |e| b.add(e.bounds) if group?(e) && !e.hidden? }
    right = b.empty? ? 0 : b.max.x
    inst = model.entities.add_instance(df, Geom::Transformation.translation([right + df.bounds.width * 0.15 - df.bounds.min.x, 0, 0]))
    inst.make_unique
    inst.set_attribute(TAG, 'ban', true)
    inst.name = 'Component#49 + bao cat'
    inst
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    srcs = find49(model)
    loaded = nil
    if srcs.empty?
      loaded = nil
      model.start_operation('Bao cat len khung', true)
      model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
      loaded = load49(model)
      model.abort_operation
    end
    if srcs.empty? && loaded.nil?
      return UI.messagebox('Không thấy Component#49 trong mô hình và không có file Component_49.skp trong Tải về / Desktop / Documents.\nKhông cần chọn gì: để file Component_49.skp vào thư mục Tải về rồi chạy lại.')
    end
    model.start_operation('Bao cat len khung', true)
    kq = []
    begin
      model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
      rnd = Random.new(7)
      if srcs.empty?
        inst = load49(model)
        kq << decorate(model, inst, rnd)
      else
        srcs.each { |s| kq << build(model, s, rnd) }
      end
      model.commit_operation
    rescue StandardError => err
      model.abort_operation
      return UI.messagebox("Lỗi: #{err.message}\n#{err.backtrace.first(3).join("\n")}\nChụp gửi Claude.")
    end
    model.selection.clear
    UI.messagebox("Đã đặt bao cát lên chân khung (tự tìm Component#49, không cần chọn gì):\n#{kq.join("\n")}\nBản gốc không đổi; bao cũ trong bản mới chỉ bị ẩn. Chạy lại sẽ thay bản này. Chưa vừa ý thì Ctrl+Z.")
  end
end

if defined?(Sketchup)
  PhucBaoCat.start
else
  puts PhucBaoCat.tu_kiem ? 'tự kiểm OK' : 'tự kiểm LỖI'
end
