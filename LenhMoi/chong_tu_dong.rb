# encoding: UTF-8
# Bấm Chạy là xong: tự tìm thanh đứng của khung, chép phương án sang kế bên, dựng chống khung tam giác thấp dần.
# Thứ tự cao -> thấp = trái -> phải theo góc đang nhìn. Bản gốc giữ nguyên.
# shortcut: chỉ nhận thanh đứng là khối hộp vật liệu "Go khung" (do tool Khung gân dựng).
module PhucChongTuDong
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

  # khoảng cách từ (px,py) theo hướng (nx,ny) tới đoạn mép đế gần nhất; nil nếu không cắt
  def self.hit(px, py, nx, ny, segs)
    segs.map do |a, b|
      ex = b.x - a.x
      ey = b.y - a.y
      d = nx * ey - ny * ex
      next if d.abs < 1e-9
      t = ((a.x - px) * ey - (a.y - py) * ex) / d
      u = ((a.x - px) * ny - (a.y - py) * nx) / d
      t if t > 0 && u >= -0.001 && u <= 1.001
    end.compact.min
  end

  # đường cong mượt (Catmull-Rom) đi qua các điểm
  def self.smooth(q)
    return q if q.size < 3
    out = []
    (0...q.size - 1).each do |i|
      a, b, c, d = q[[i - 1, 0].max], q[i], q[i + 1], q[[i + 2, q.size - 1].min]
      8.times do |j|
        t = j / 8.0
        v = %i[x y z].map do |m|
          p0, p1, p2, p3 = a.send(m), b.send(m), c.send(m), d.send(m)
          0.5 * (2 * p1 + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t * t * t)
        end
        out << Geom::Point3d.new(*v)
      end
    end
    out << q.last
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

  # khung tam giác như ảnh mẫu: thanh sàn, 2 tầng giằng ngang, 1 xiên ngược (thanh xiên chính dựng riêng)
  def self.truss(ents, p, h, reach, s, mat)
    n = p[:n]
    t = s * 0.7
    at = lambda do |out, z|
      Geom::Point3d.new(p[:x] + n.x * out, p[:y] + n.y * out, p[:floor] + z)
    end
    a = at.call(0, t / 2)
    b = at.call(reach, t / 2)
    bar(ents, a, b, t, [a, n], [b, n], mat)
    [1 / 3.0, 2 / 3.0].each do |f|
      c = at.call(0, h * f)
      d = at.call(reach * (1 - f), h * f)
      bar(ents, c, d, t, [c, n], [d, n], mat)
    end
    e = at.call(0, t)
    j = at.call(reach * 2 / 3.0, h / 3.0)
    bar(ents, e, j, t, [e, n], [j, up], mat)
  end

  def self.build(model, picks, src, o, segs = [])
    deg, h0, h1, tie, mode, pct, style, bags = o
    model.start_operation('Cây chống chuyển dần', true)
    mat = model.materials['Go khung']
    unless mat
      mat = model.materials.add('Go khung')
      mat.color = Sketchup::Color.new(222, 184, 135)
    end
    n_old = model.active_entities.grep(Sketchup::Group).count { |x| x.name.start_with?('Phuong an chong') }
    box = Geom::BoundingBox.new
    src.each { |e| box.add(e.bounds) if e.valid? }
    all = model.active_entities.add_group
    all.name = "Phuong an chong #{n_old + 1}"
    copy_into(all.entities, src)
    g = all.entities.add_group
    g.name = 'Chong chuyen dan'
    edge = []
    feet = []
    skipped = 0
    sack = nil
    if bags
      sack = model.materials['Bao cat']
      unless sack
        sack = model.materials.add('Bao cat')
        sack.color = Sketchup::Color.new(158, 140, 112)
      end
    end
    tan = Math.tan(deg * Math::PI / 180)
    picks.each_with_index do |p, k|
      h = p[:tall] * lerp(h0, h1, k, picks.size) / 100.0
      margin = p[:tall] * pct / 100.0
      if mode == 2
        t = hit(p[:x], p[:y], p[:n].x, p[:n].y, segs)
        h = t ? [(t - margin) * tan, p[:tall]].min : 0
        if h < p[:tall] * 0.1
          skipped += 1
          next
        end
      end
      s = p[:width] * 0.8
      n = p[:n]
      wall = Geom::Point3d.new(p[:x], p[:y], p[:floor] + h)
      reach = h / tan
      edge << Geom::Point3d.new(wall.x + n.x * (reach + margin), wall.y + n.y * (reach + margin), p[:floor])
      foot = Geom::Point3d.new(wall.x + n.x * reach, wall.y + n.y * reach, p[:floor])
      one = g.entities.add_group
      one.name = "Chong #{k + 1}"
      bar(one.entities, wall, foot, s, [wall, n], [foot, up], mat)
      if style == 2
        truss(one.entities, p, h, reach, s, mat)
        pin = Geom::Point3d.new(foot.x - n.x * s * 1.5, foot.y - n.y * s * 1.5, p[:floor] + s * 1.05)
        feet << [pin, s]
        bag(one.entities, Geom::Point3d.new(pin.x, pin.y, pin.z + s * 0.35), s * 2, sack) if sack
        next
      end
      next unless tie
      a = Geom::Point3d.new(p[:x], p[:y], p[:floor] + h / 3.0)
      b = Geom::Point3d.new(a.x + n.x * reach * 2 / 3.0, a.y + n.y * reach * 2 / 3.0, a.z)
      bar(one.entities, a, b, s * 0.7, [a, n], [b, n], mat)
    end
    if feet.size > 1
      rail = g.entities.add_group
      rail.name = 'Thanh noi chan'
      feet.each_cons(2) do |(a, s), (b, _)|
        v = (b - a).normalize
        bar(rail.entities, a, b, s * 0.7, [a, v], [b, v], mat)
      end
    end
    if mode == 1 && edge.size > 1
      d = g.entities.add_group
      d.name = 'Mep de theo chong'
      d.entities.add_curve(smooth(edge))
    end
    all.transform!(Geom::Transformation.translation([box.width * 1.15 * (n_old + 1), 0, 0]))
    model.commit_operation
    [skipped, all]
  end

  def self.old_name?(e)
    e.name.to_s =~ /\A(Cay chong|Chong chuyen dan|Phuong an chong)/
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

  def self.start
    model = Sketchup.active_model
    found = scan(model.active_entities, Geom::Transformation.new, { dung: [], ngang: [], xien: [] })
    view = model.active_view
    picks = found[:dung].map { |s| pick_of(s, found[:ngang]) }.compact
    picks = picks.sort_by { |p| view.screen_coords(Geom::Point3d.new(p[:x], p[:y], p[:floor])).x }
    if picks.empty?
      return UI.messagebox("Không tìm được thanh đứng.\nThanh đứng gỗ: #{found[:dung].size}, thanh ngang: #{found[:ngang].size}.\nChụp màn hình thông báo này gửi Claude.")
    end
    src = model.selection.empty? ? around(model, picks) : model.selection.to_a
    model.selection.clear
    _skipped, all = build(model, picks, src, [60.0, 85.0, 40.0, true, 1, 10.0, 2, true])
    model.start_operation('Ẩn chống cũ trong bản chép', true, false, true)
    all.entities.to_a.each { |e| hide_old(e) if group?(e) && e.name.to_s != 'Chong chuyen dan' }
    model.commit_operation
    view.zoom(src + [all])
    UI.messagebox("Đã dựng #{picks.size} khung chống ở phương án kế bên (chép #{src.size} vật).\nChưa vừa ý thì Ctrl+Z.")
  end
end

PhucChongTuDong.start
