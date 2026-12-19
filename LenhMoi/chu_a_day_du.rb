# encoding: UTF-8
# Phương án chống MỚI kế bên theo ảnh mẫu: mọi thanh đứng dùng chung một kiểu khung chữ A.
# Mỗi nhịp: chân xiên kép + miếng đệm, thanh chống ngược, giằng ngang kẹp hai bên, thanh sàn + thanh chéo dưới.
# Giữa các nhịp: thanh nối dọc, thanh chân; bao cát chất lộn xộn đè chân (dùng mẫu Sand bags set nếu có trong mô hình).
# Bản cũ giữ nguyên, miếng đế chưa sửa. shortcut: chưa vẽ bu lông.
module PhucChongChuA
  # tên nhóm chống cũ (không gồm "Phuong an chong" là cả phương án)
  def self.old_name?(e)
    e.name.to_s =~ /\A(Cay chong|Chong |Thanh noi chan|Mep de|He chong)/
  end

  def self.up
    Geom::Vector3d.new(0, 0, 1)
  end

  # vị trí k trong n cây, nội suy đều từ a đến b
  def self.lerp(a, b, k, n)
    n < 2 ? b : a + (b - a) * k / (n - 1).to_f
  end

  # thanh tiết diện s×s từ a đến b; mỗi đầu cắt phẳng theo mặt (điểm, pháp tuyến)
  def self.bar(ents, a, b, s, cut_a, cut_b, mat)
    v = b - a
    return if v.length < s
    v.normalize!
    side = v.cross(up)
    side = Geom::Vector3d.new(1, 0, 0) if side.length < 0.001
    side.normalize!
    top = side.cross(v).normalize
    ring = lambda do |p, cut|
      [[-1, -1], [1, -1], [1, 1], [-1, 1]].map do |x, y|
        q = Geom::Point3d.new(p.x + (side.x * x + top.x * y) * s / 2,
                              p.y + (side.y * x + top.y * y) * s / 2,
                              p.z + (side.z * x + top.z * y) * s / 2)
        c, m = cut
        t = ((c - q) % m) / (v % m)
        Geom::Point3d.new(q.x + v.x * t, q.y + v.y * t, q.z + v.z * t)
      end
    end
    q = ring.call(a, cut_a) + ring.call(b, cut_b)
    g = ents.add_group
    mid = Geom::Point3d.new(q.map(&:x).sum / 8.0, q.map(&:y).sum / 8.0, q.map(&:z).sum / 8.0)
    [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]].each do |ix|
      f = g.entities.add_face(ix.map { |k| q[k] })
      f.reverse! if f.normal % (f.vertices[0].position - mid) < 0
    end
    g.material = mat
    g
  end

  # chép vật đang chọn vào một group mới, không đụng bản gốc
  def self.copy_into(ents, list)
    list.each do |e|
      next unless e.valid?
      case e
      when Sketchup::Group, Sketchup::ComponentInstance
        c = ents.add_instance(e.definition, e.transformation)
        c.name = e.name
        c.material = e.material
        c.layer = e.layer
      when Sketchup::Edge
        l = ents.add_line(e.start.position, e.end.position)
        if l
          l.soft = e.soft?
          l.smooth = e.smooth?
        end
      when Sketchup::Face
        f = ents.add_face(e.outer_loop.vertices.map(&:position))
        next unless f
        f.material = e.material
        f.back_material = e.back_material
        e.loops.reject(&:outer?).each do |hole|
          h = ents.add_face(hole.vertices.map(&:position))
          ents.erase_entities(h) if h
        end
      end
    end
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  # khối hộp gỗ -> [loại, các đỉnh]; loại: :dung, :ngang, :xien
  def self.wood_box(e, tr)
    return unless e.material && e.material.name == 'Go khung'
    pts = e.definition.entities.grep(Sketchup::Face).flat_map(&:vertices).uniq.map { |v| v.position.transform(tr) }
    return unless pts.size == 8
    zs = pts.map(&:z)
    dz = zs.max - zs.min
    span = pts.combination(2).map { |p, q| Math.hypot(p.x - q.x, p.y - q.y) }.max
    kind = if dz > span * 5 then :dung
           elsif span > dz * 4 then :ngang
           else
             d = pts.map { |q| Math.sqrt((q.x - pts[0].x)**2 + (q.y - pts[0].y)**2 + (q.z - pts[0].z)**2) }.sort
             d[2] < d[-1] * 0.15 ? :xien : :tam
           end
    [kind, pts]
  end

  def self.scan(ents, tr, out)
    ents.each do |e|
      next unless group?(e) && !e.hidden? && e.layer.visible? && !old_name?(e)
      t = tr * e.transformation
      box = wood_box(e, t)
      if box
        (out[box[0]] ||= []) << box[1]
      else
        scan(e.definition.entities, t, out)
      end
    end
    out
  end

  def self.center(pts)
    [pts.map(&:x).sum / pts.size.to_f, pts.map(&:y).sum / pts.size.to_f, pts.map(&:z).sum / pts.size.to_f]
  end

  # hướng chống = từ thanh ngang trên cùng gần nhất ra phía thanh đứng
  def self.pick_of(stud, rails)
    cx, cy, = center(stud)
    floor = stud.map(&:z).min
    tall = stud.map(&:z).max - floor
    best = nil
    rails.each do |r|
      rx, ry, rz = center(r)
      next if rz < floor + tall * 0.7 || rz > floor + tall * 1.3
      # trục của thanh = trục chính của các đỉnh trên mặt bằng (không lấy đường chéo)
      sxx = r.map { |p| (p.x - rx)**2 }.sum
      syy = r.map { |p| (p.y - ry)**2 }.sum
      sxy = r.map { |p| (p.x - rx) * (p.y - ry) }.sum
      ang = Math.atan2(2 * sxy, sxx - syy) / 2
      ux = Math.cos(ang)
      uy = Math.sin(ang)
      reach = r.map { |p| ((p.x - rx) * ux + (p.y - ry) * uy).abs }.max
      along = (cx - rx) * ux + (cy - ry) * uy
      side = (cx - rx) * -uy + (cy - ry) * ux
      next if along.abs > reach + 1 || side.abs < 0.001
      best = [side.abs, -uy * (side <=> 0), ux * (side <=> 0), ux, uy] if !best || side.abs < best[0]
    end
    return unless best
    dist, nx, ny, ux, uy = best
    return if dist > tall * 0.3
    out = stud.map { |p| (p.x - cx) * nx + (p.y - cy) * ny }.max
    wide = stud.map { |p| (p.x - cx) * ux + (p.y - cy) * uy }
    { x: cx + nx * out, y: cy + ny * out, n: Geom::Vector3d.new(nx, ny, 0), floor: floor, tall: tall, width: wide.max - wide.min }
  end

  # ẩn chống cũ nằm sâu trong BẢN CHÉP (tách riêng trước để bản gốc không đổi)
  def self.old_prop?(e)
    return true if old_name?(e)
    box = wood_box(e, e.transformation)
    box && box[0] == :xien
  end

  def self.has_old?(e)
    e.definition.entities.any? { |c| group?(c) && (old_prop?(c) || has_old?(c)) }
  end

  def self.hide_old(e)
    return unless has_old?(e)
    e.make_unique
    e.definition.entities.to_a.each do |c|
      next unless group?(c)
      old_prop?(c) ? (c.hidden = true) : hide_old(c)
    end
  end

  # mọi thứ đang hiện; chỉ bỏ vật ở rất xa (địa hình, bối cảnh) và chống cũ
  def self.around(model, picks)
    xs = picks.map { |p| p[:x] }
    ys = picks.map { |p| p[:y] }
    pad = [(xs.max - xs.min), (ys.max - ys.min)].max * 3
    model.active_entities.to_a.select do |e|
      next false unless group?(e) || e.is_a?(Sketchup::Edge) || e.is_a?(Sketchup::Face)
      next false if e.hidden? || !e.layer.visible?
      next false if group?(e) && old_prop?(e)
      c = e.bounds.center
      c.x >= xs.min - pad && c.x <= xs.max + pad && c.y >= ys.min - pad && c.y <= ys.max + pad
    end
  end

  # bao cát: khối 8 cạnh, đáy to, miệng túm lại
  def self.bag(ents, c, r, mat)
    ring = lambda do |rad, z|
      (0...8).map { |i| Geom::Point3d.new(c.x + rad * Math.cos(i * Math::PI / 4), c.y + rad * Math.sin(i * Math::PI / 4), c.z + z) }
    end
    rings = [ring.call(r * 0.8, 0), ring.call(r, r * 0.6), ring.call(r * 0.35, r * 1.8), ring.call(r * 0.5, r * 2.1)]
    g = ents.add_group
    g.entities.add_face(rings[0])
    g.entities.add_face(rings[-1])
    rings.each_cons(2) do |a, b|
      8.times { |i| g.entities.add_face(a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]) }
    end
    g.material = mat
  end

  def self.pt(p, out, z, side = 0)
    n = p[:n]
    Geom::Point3d.new(p[:x] + n.x * out - n.y * side, p[:y] + n.y * out + n.x * side, p[:floor] + z)
  end

  # o = [đỉnh chân xiên %, chân vươn ra %, giằng thấp %, giằng cao %] theo chiều cao thanh đứng
  def self.frame(ents, p, o, mat)
    h = p[:tall]
    w = p[:width]
    s = w * 0.4
    c = w * 0.5
    top, reach, low, high = o.map { |v| h * v / 100.0 }
    n = p[:n]
    t = Geom::Vector3d.new(-n.y, n.x, 0)
    leg = ->(z) { reach * (1 - z / top) }
    [-1, 1].each do |k|
      a = pt(p, 0, top, k * (w / 2 - s / 2))
      b = pt(p, reach, 0, k * (w / 2 - s / 2))
      bar(ents, a, b, s, [pt(p, 0, top), n], [b, up], mat)
    end
    # miếng đệm giữa hai thanh chân xiên
    dir = (pt(p, reach, 0) - pt(p, 0, top)).normalize
    [0.2, 0.5, 0.8].each do |f|
      m = pt(p, reach * f, top * (1 - f))
      a = Geom::Point3d.new(m.x - dir.x * w * 1.5, m.y - dir.y * w * 1.5, m.z - dir.z * w * 1.5)
      b = Geom::Point3d.new(m.x + dir.x * w * 1.5, m.y + dir.y * w * 1.5, m.z + dir.z * w * 1.5)
      bar(ents, a, b, w - 2 * s, [a, dir], [b, dir], mat)
    end
    # thanh chống ngược: từ chân xiên (cao) về thanh đứng (ngay trên giằng thấp)
    a = pt(p, 0, low + s)
    z = top * 0.82
    b = pt(p, leg.call(z), z)
    bar(ents, a, b, c, [a, n], [b, n], mat)
    # thanh sàn và thanh chéo tam giác dưới
    a = pt(p, -w, s / 2)
    b = pt(p, reach + w * 1.6, s / 2)
    bar(ents, a, b, s, [a, n], [b, n], mat)
    a = pt(p, 0, s)
    b = pt(p, leg.call(low), low)
    bar(ents, a, b, s, [a, n], [b, n], mat)
    # giằng ngang kẹp hai bên, ló qua chân xiên một đoạn
    [[low, w * 1.6], [high, w]].each do |zz, stub|
      [-1, 1].each do |k|
        side = k * (w / 2 + c / 2)
        a = pt(p, -w, zz, side)
        b = pt(p, leg.call(zz) + stub, zz, side)
        bar(ents, a, b, c, [a, n], [b, n], mat)
      end
    end
  end

  # ghép các nhịp kề nhau trên cùng một mặt tường
  def self.pairs(picks)
    out = []
    picks.each do |a|
      t = [-a[:n].y, a[:n].x]
      near = picks.map do |b|
        next if a.equal?(b)
        next if a[:n].x * b[:n].x + a[:n].y * b[:n].y < 0.98
        dx = b[:x] - a[:x]
        dy = b[:y] - a[:y]
        d = dx * t[0] + dy * t[1]
        next unless d > 0 && d < a[:tall] * 1.2
        next if (dx * a[:n].x + dy * a[:n].y).abs > a[:width] * 3 || (b[:floor] - a[:floor]).abs > a[:width]
        [d, b]
      end.compact.min_by(&:first)
      out << [a, near[1]] if near
    end
    out
  end

  # thanh nối dọc ở giằng cao + thanh chạy trước chân, nối liền các nhịp
  def self.rails(ents, a, b, o, mat)
    w = a[:width]
    s = w * 0.4
    top, reach, _low, high = o.map { |v| a[:tall] * v / 100.0 }
    [[reach * (1 - high / top) + w * 0.6, high + s], [reach + w, s * 1.5]].each do |out, z|
      p = pt(a, out, z)
      q = pt(b, out, z)
      v = (q - p).normalize
      from = Geom::Point3d.new(p.x - v.x * w, p.y - v.y * w, p.z)
      to = Geom::Point3d.new(q.x + v.x * w, q.y + v.y * w, q.z)
      bar(ents, from, to, s, [from, v], [to, v], mat)
    end
  end

  # một bao đơn trong bộ "Sand bags set" (tên Component_35, vật liệu zparty40)
  def self.bag_sample(model)
    return unless model.materials['zparty40']
    model.definitions.to_a.find { |d| d.name.start_with?('Component_35') }
  end

  # chất 2-4 bao ở mỗi chân, xoay nghiêng ngẫu nhiên, có bao đè lên nhau
  def self.pile(model, ents, p, o, sack, sample, rnd)
    w = p[:width]
    len = p[:tall] * 0.22
    base = p[:tall] * o[1] / 100.0 - w * 1.5
    spots = [[0.0, 0.0, 0], [0.1, 0.65, 0], [-0.55, -0.4, 0], [-0.05, 0.25, 1]]
    keep = [spots[0], spots[3]] + spots[1, 2].sample(rnd.rand(3), random: rnd)
    keep.each do |dx, dy, level|
      at = pt(p, base + (dx + rnd.rand(-0.15..0.15)) * len, w * 0.4 + level * len * 0.3, (dy + rnd.rand(-0.15..0.15)) * len)
      yaw = rnd.rand(0.0..Math::PI * 2)
      tilt = rnd.rand(-0.3..0.3)
      axis = Geom::Vector3d.new(Math.cos(yaw), Math.sin(yaw), 0)
      if sample
        box = sample.bounds
        k = len / [box.width, box.height, box.depth].max.to_f
        c = box.center
        t = Geom::Transformation.translation([at.x, at.y, at.z]) *
            Geom::Transformation.rotation([0, 0, 0], up, yaw) *
            Geom::Transformation.scaling(k) *
            Geom::Transformation.translation([-c.x, -c.y, -box.min.z])
        one = ents.add_instance(sample, t)
        one.material = model.materials['zparty40']
        one.transform!(Geom::Transformation.rotation(at, axis, tilt))
        one.transform!(Geom::Transformation.translation([0, 0, at.z - one.bounds.min.z]))
      else
        bag(ents, at, len * 0.3 * rnd.rand(0.8..1.15), sack)
        ents.to_a.last.transform!(Geom::Transformation.rotation(at, axis, tilt))
      end
    end
  end

  def self.material(model, name, rgb)
    model.materials[name] || model.materials.add(name).tap { |m| m.color = Sketchup::Color.new(*rgb) }
  end

  def self.options
    model = Sketchup.active_model
    model.active_entities.to_a.select { |e| group?(e) && !e.hidden? && e.name.to_s.start_with?('Phuong an chong') }
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    got = UI.inputbox(['Đỉnh chân xiên (% chiều cao)', 'Chân vươn ra (% chiều cao)', 'Giằng thấp (%)', 'Giằng cao (%)', 'Thanh nối + bao cát (1 = có, 0 = không)'],
                      [92.0, 50.0, 22.0, 58.0, 1], 'Khung chống chữ A theo ảnh mẫu')
    return unless got
    o = got[0, 4]
    sel = [] # không dùng vùng chọn: tự tìm trong toàn model
    old = sel.empty? ? options.max_by { |e| e.name.to_s[/\d+/].to_i } : nil
    n_old = options.map { |e| e.name.to_s[/\d+/].to_i }.max.to_i

    model.start_operation('Khung chống chữ A kế bên', true)
    far = options.map { |e| e.bounds.max.x }.max
    if old
      from = old.bounds
      dx = far - from.min.x + from.width * 0.15
      copy = model.active_entities.add_instance(old.definition, Geom::Transformation.translation([dx, 0, 0]) * old.transformation)
      copy.make_unique
    else
      list = sel
      if list.empty?
        found = scan(model.active_entities, Geom::Transformation.new, { dung: [], ngang: [], xien: [] })
        base = found[:dung].map { |q| pick_of(q, found[:ngang]) }.compact
        list = around(model, base) unless base.empty?
      end
      box = Geom::BoundingBox.new
      list.each { |e| box.add(e.bounds) }
      copy = model.active_entities.add_group
      copy_into(copy.entities, list)
      dx = list.empty? ? 0 : [far.to_f, box.max.x].max - box.min.x + box.width * 0.15
      copy.transform!(Geom::Transformation.translation([dx, 0, 0]))
    end
    copy.name = "Phuong an chong #{n_old + 1}"

    # ẩn mọi cây chống cũ trong bản chép rồi mới tìm thanh đứng
    copy.definition.entities.to_a.each do |e|
      next unless group?(e)
      old_prop?(e) ? (e.hidden = true) : hide_old(e)
    end
    found = scan(copy.definition.entities, copy.transformation, { dung: [], ngang: [], xien: [] })
    picks = found[:dung].map { |q| pick_of(q, found[:ngang]) }.compact
    if picks.empty?
      model.abort_operation
      return UI.messagebox("Không tìm được thanh đứng (đứng #{found[:dung].size}, ngang #{found[:ngang].size}).\nChụp thông báo này gửi Claude.")
    end
    mat = material(model, 'Go khung', [222, 184, 135])
    white = material(model, 'Ghe trang', [236, 232, 224])
    # tính theo toạ độ ngoài, dựng trong một nhóm riêng rồi đưa vào bản chép
    g = model.active_entities.add_group
    picks.each_with_index do |p, k|
      one = g.entities.add_group
      one.name = "Chong #{k + 1}"
      frame(one.entities, p, o, mat)
    end
    links = pairs(picks)
    sample = nil
    if got[4].to_i == 1
      sack = material(model, 'Bao cat', [158, 140, 112])
      sample = bag_sample(model)
      rnd = Random.new(7)
      links.each { |a, b| rails(g.entities, a, b, o, mat) }
      picks.each { |p| pile(model, g.entities, p, o, sack, sample, rnd) }
    end
    inner = copy.definition.entities.add_instance(g.definition, copy.transformation.inverse * g.transformation)
    inner.name = 'He chong chu A'
    g.erase!
    model.commit_operation
    model.selection.clear
    model.active_view.zoom([copy])
    note = if got[4].to_i != 1 then ''
           elsif sample then "\nBao cát: lấy mẫu có trong mô hình."
           else "\nBao cát: chưa thấy mẫu Sand bags set nên dùng bao tự vẽ."
           end
    UI.messagebox("Đã dựng #{picks.size} khung chữ A ở phương án kế bên.#{note}\nMiếng đế giữ nguyên. Chưa vừa ý thì Ctrl+Z.")
  end
end

# Vá trên "He chong chu A" đã dựng, không dựng lại:
# 1) thay bao tự vẽ bằng bao trong file Sand bags set (.skp); 2) bấm vào khung nào thì ẩn chống chỗ đó.
# Chỉ ẩn, không xoá. shortcut: bao thuộc khung gần nhất theo mặt bằng.
module PhucBoChong
  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.frame?(e)
    group?(e) && e.name.to_s =~ /\AChong \d+\z/
  end

  def self.he_chong(ents, out = [])
    ents.each do |e|
      next unless group?(e) && !e.hidden?
      e.name.to_s == 'He chong chu A' ? out << e : he_chong(e.definition.entities, out)
    end
    out
  end

  # bao = bao mẫu, hoặc khối tự vẽ nhiều hơn 6 mặt (thanh gỗ chỉ có 6 mặt)
  def self.bag?(e)
    return false unless group?(e) && !e.hidden? && !frame?(e)
    e.name == 'Bao cat that' || e.definition.name.start_with?('Component_35') || e.definition.entities.grep(Sketchup::Face).size > 10
  end

  def self.fake_bag?(e)
    bag?(e) && e.name != 'Bao cat that' && !e.definition.name.start_with?('Component_35')
  end

  # tự tìm file bao cát mới nhất trong Downloads
  def self.sack_file(home = ENV['USERPROFILE'] || Dir.home)
    dir = File.join(home.tr('\\', '/'), 'Downloads')
    return unless File.directory?(dir)
    found = Dir.children(dir).select { |n| n =~ /sand.?bags?.*\.skp\z/i }.map { |n| File.join(dir, n) }
    found.max_by { |f| File.mtime(f) }
  end

  # mọi khối đáy (không lồng gì thêm) kèm vị trí thật và vật liệu thừa hưởng
  def self.leaves(ents, tr = Geom::Transformation.new, mat = nil, out = [])
    ents.each do |e|
      next unless group?(e) && !e.hidden?
      t = tr * e.transformation
      m = e.material || mat
      inner = e.definition.entities
      if inner.any? { |c| group?(c) }
        leaves(inner, t, m, out)
      elsif inner.grep(Sketchup::Face).size > 6
        out << [e.definition, t, m]
      end
    end
    out
  end

  # vật liệu zparty40 có thể gán ở khối hoặc ở từng mặt
  def self.sand?(c)
    mats = [c[2]] + c[0].entities.grep(Sketchup::Face).map(&:material)
    mats.compact.any? { |m| m.name.start_with?('zparty40') }
  end

  # 8 góc hộp bao của một bao, theo toạ độ thật
  def self.corners(c)
    (0..7).map { |i| c[0].bounds.corner(i).transform(c[1]) }
  end

  def self.extent(pts)
    %i[x y z].map { |a| v = pts.map(&a); [v.min, v.max] }
  end

  def self.flattest(list)
    list.min_by do |c|
      x, y, z = extent(corners(c))
      (z[1] - z[0]) / [x[1] - x[0], y[1] - y[0]].max.to_f
    end
  end

  def self.swap_bags(model)
    hosts = he_chong(model.entities).map(&:definition).uniq
    old_bags = hosts.flat_map { |d| d.entities.to_a.select { |e| fake_bag?(e) } }
    return if old_bags.empty?
    model.start_operation('Thay bao cát', true)
    # bao đã dán sẵn trong mô hình
    src = flattest(leaves(model.entities).select { |c| c[0].name.start_with?('Component_35') && sand?(c) })
    unless src
      path = sack_file || UI.openpanel('Chọn file bao cát Sand bags set (.skp)', '', 'SketchUp|*.skp||')
      unless path
        model.abort_operation
        return UI.messagebox('Chưa chọn file bao cát nên còn bao tự vẽ. Chạy lại file này rồi chọn file .skp.')
      end
      begin
        loaded = model.definitions.load(path.tr('\\', '/'), allow_newer: true)
      rescue StandardError => err
        model.abort_operation
        return UI.messagebox("Không nạp được file bao cát:\n#{err.message}")
      end
      all = loaded ? leaves(loaded.entities) : []
      named = all.select { |c| c[0].name.start_with?('Component_35') }
      src = flattest(named.empty? ? all : named)
      unless src
        seen = loaded ? loaded.entities.to_a.map { |e| e.class.name.split('::').last }.tally : {}
        model.abort_operation
        return UI.messagebox("Không lấy được bao nào trong #{File.basename(path)}.\nBên trong: #{seen}\nChụp thông báo này gửi Claude.")
      end
    end
    up = Geom::Vector3d.new(0, 0, 1)
    rnd = Random.new(7)
    x, y, z = extent(corners(src))
    long = [x[1] - x[0], y[1] - y[0]].max.to_f
    count = 0
    hosts.each do |d|
      d.entities.to_a.each do |old|
        next unless fake_bag?(old)
        bb = old.bounds
        k = [bb.width, bb.height].max / 0.6 / long
        t = Geom::Transformation.translation([bb.center.x, bb.center.y, bb.min.z]) *
            Geom::Transformation.rotation([0, 0, 0], up, rnd.rand(0.0..Math::PI * 2)) *
            Geom::Transformation.scaling(k) *
            Geom::Transformation.translation([-(x[0] + x[1]) / 2, -(y[0] + y[1]) / 2, -z[0]]) *
            src[1]
        one = d.entities.add_instance(src[0], t)
        one.name = 'Bao cat that'
        one.material = src[2] if src[2]
        old.hidden = true
        count += 1
      end
    end
    model.commit_operation
    UI.messagebox("Đã thay #{count} bao bằng bao cát của bạn.")
  end

  def self.plan_dist(a, b)
    Math.hypot(a.x - b.x, a.y - b.y)
  end

  # ẩn khung, bao của khung đó và thanh nối gác vào nó
  def self.hide_frame(ents, frame)
    frames = ents.to_a.select { |e| frame?(e) && !e.hidden? }
    fb = frame.bounds
    grow = [fb.width, fb.height].min
    ents.to_a.each do |e|
      next if !group?(e) || e.hidden? || frame?(e)
      if bag?(e)
        near = frames.min_by { |f| plan_dist(f.bounds.center, e.bounds.center) }
        e.hidden = true if near == frame
      else
        pts = e.definition.entities.grep(Sketchup::Face).flat_map(&:vertices).map { |v| v.position.transform(e.transformation) }
        ends = pts.combination(2).max_by { |a, b| a.distance(b) }
        touch = ends && ends.any? do |p|
          p.x >= fb.min.x - grow && p.x <= fb.max.x + grow && p.y >= fb.min.y - grow && p.y <= fb.max.y + grow
        end
        e.hidden = true if touch
      end
    end
    frame.hidden = true
  end

  class Picker
    def activate
      Sketchup.status_text = 'Bấm vào khung chống cần bỏ. Phím cách hoặc Esc để xong. Ctrl+Z để lấy lại.'
    end

    def resume(_view)
      activate
    end

    def onCancel(_reason, _view)
      Sketchup.active_model.select_tool(nil)
    end

    def onLButtonDown(_flags, x, y, view)
      ph = view.pick_helper
      ph.do_pick(x, y)
      (0...ph.count).each do |i|
        path = ph.path_at(i)
        k = path.index { |e| PhucBoChong.frame?(e) }
        next unless k && k > 0
        model = view.model
        model.start_operation('Bỏ chống', true)
        PhucBoChong.hide_frame(path[k - 1].definition.entities, path[k])
        model.commit_operation
        view.invalidate
        return
      end
      Sketchup.status_text = 'Chỗ đó không phải khung chống. Bấm vào thanh gỗ của khung.'
    end
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    return UI.messagebox('Không thấy "He chong chu A". Chạy file khung chống chữ A trước.') if he_chong(model.entities).empty?
    swap_bags(model)
    UI.messagebox('Giờ bấm vào từng khung ở chỗ không cần chống. Xong thì bấm phím cách.')
    model.select_tool(Picker.new)
  end
end

# chạy trọn bộ: chưa có khung chữ A thì dựng, rồi thay bao và bấm bỏ chống
model = Sketchup.active_model
model.close_active while model.active_path
PhucChongChuA.start if PhucBoChong.he_chong(model.entities).empty?
PhucBoChong.start unless PhucBoChong.he_chong(model.entities).empty?
