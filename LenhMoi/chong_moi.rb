# encoding: UTF-8
# Dựng phương án MỚI kế bên từ cây chống đang có: chân ra mép đế + khoảng cách, cao thấp dần theo đường cong.
# Chỉ lấy những cây CÒN LẠI (cây đã xoá không thêm lại). Bản cũ giữ nguyên.
# shortcut: mép đế = chỗ tia bắn thẳng xuống theo hướng chống không còn gặp mặt đế.
module PhucChongMoi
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


  def self.points(e, tr, out = [])
    e.definition.entities.each do |c|
      if group?(c)
        points(c, tr * c.transformation, out)
      elsif c.is_a?(Sketchup::Face)
        c.vertices.each { |v| out << v.position.transform(tr) }
      end
    end
    out.uniq { |p| [p.x.round(3), p.y.round(3), p.z.round(3)] }
  end

  def self.mean(q)
    Geom::Point3d.new(*center(q))
  end

  # đọc 1 cây chống: thanh xiên chính là thanh cao nhất; 4 đỉnh thấp = chân, 4 đỉnh cao = điểm tì
  def self.read(one, tr)
    t = tr * one.transformation
    subs = one.definition.entities.to_a.select { |c| group?(c) && !c.hidden? }
    bars = subs.reject { |c| c.material && c.material.name == 'Bao cat' }
    main = bars.map { |c| points(c, t * c.transformation) }.select { |q| q.size == 8 }.max_by { |q| q.map(&:z).max }
    return unless main
    q = main.sort_by(&:z)
    foot = mean(q.first(4))
    top = q.last(4)
    wall = mean(top)
    v = Geom::Vector3d.new(foot.x - wall.x, foot.y - wall.y, 0)
    return if v.length < 0.001
    v.normalize!
    wide = top.map { |p| (p.x - wall.x) * -v.y + (p.y - wall.y) * v.x }
    { one: one, wall: wall, foot: foot, n: v, s: wide.max - wide.min, h: wall.z - foot.z,
      truss: bars.size > 1, bag: subs.size > bars.size }
  end

  def self.ground(model, x, y, z)
    hit = model.raytest([Geom::Point3d.new(x, y, z), Geom::Vector3d.new(0, 0, -1)], true)
    hit && hit[0].z
  end

  # khoảng cách từ mặt thanh đứng tới mép đế theo hướng chống; nil nếu không thấy mép
  def self.rim(model, p)
    z = p[:foot].z + 300.mm
    at = ->(d) { ground(model, p[:wall].x + p[:n].x * d, p[:wall].y + p[:n].y * d, z) }
    base = at.call(100.mm)
    return unless base && (base - p[:foot].z).abs < 300.mm
    off = 0
    (3..300).each do |i|
      g = at.call(i * 50.mm)
      off = (g.nil? || g < base - 30.mm) ? off + 1 : 0
      return (i - 3) * 50.mm + 25.mm if off == 3
    end
    nil
  end

  # cao giữ lâu rồi mới đổ xuống, giống đường đỏ
  def self.height(h0, h1, t)
    h0 - (h0 - h1) * t * t
  end

  def self.prop?(e)
    group?(e) && !e.hidden? && e.name.to_s =~ /\AChong \d+\z/
  end

  # mọi nhóm đang chứa cây chống, ở bất kỳ tầng nào -> đường dẫn từ ngoài vào
  def self.find(ents, path = [], out = [])
    ents.each do |e|
      next unless group?(e) && !e.hidden? && e.layer.visible?
      way = path + [e]
      out << way if e.definition.entities.any? { |c| prop?(c) }
      find(e.definition.entities, way, out)
    end
    out
  end

  # ưu tiên phương án số lớn nhất, rồi nhóm nhiều cây nhất
  def self.latest(model)
    find(model.active_entities).max_by do |way|
      [way.map { |e| e.name.to_s[/\APhuong an chong (\d+)/, 1].to_i }.max,
       way.last.definition.entities.count { |c| prop?(c) }]
    end
  end

  def self.world(way)
    way.reduce(Geom::Transformation.new) { |t, e| t * e.transformation }
  end

  # chép cả phương án (nhóm cha của nhóm cây chống) ra kế bên; trả về đường dẫn trong bản chép
  def self.duplicate(model, way)
    src = way.size > 1 ? way[0..-2] : way
    old = src.last
    box = Geom::BoundingBox.new
    model.active_entities.each { |e| box.add(e.bounds) if group?(e) && e.name.to_s.start_with?('Phuong an chong') }
    box.add(way.first.bounds)
    width = way.first.bounds.width
    dx = box.max.x - way.first.bounds.min.x + width * 0.15
    n = model.active_entities.to_a.map { |e| group?(e) ? e.name.to_s[/\APhuong an chong (\d+)/, 1].to_i : 0 }.max.to_i
    copy = model.active_entities.add_instance(old.definition, Geom::Transformation.translation([dx, 0, 0]) * world(src))
    copy.make_unique
    copy.name = "Phuong an chong #{n + 1}"
    copy.material = old.material
    return [copy] if way.size == 1
    want = old.definition.entities.to_a.index(way.last)
    g = copy.definition.entities.to_a[want]
    g.make_unique
    [copy, g]
  end

  def self.start
    model = Sketchup.active_model
    # đang mở trong nhóm nào thì thoát ra ngoài hết
    model.close_active while model.active_path
    way = latest(model)
    return UI.messagebox("Không thấy cây chống nào (nhóm tên \"Chong 1\", \"Chong 2\"...).\nMở Window > Outliner, chụp gửi Claude.") unless way
    got = UI.inputbox(['Chân cách mép đế, mm (số âm = vào trong đế)', 'Đầu cao (% thanh đứng)', 'Đầu thấp (% thanh đứng)'],
                      [200.0, 85.0, 15.0], 'Phương án chống mới: chân theo mép đế, thấp dần')
    return unless got
    gap, h0, h1 = got
    model.start_operation('Phương án chống mới kế bên', true)
    way = duplicate(model, way)
    all = way.first
    g = way.last
    tr = world(way)
    list = g.definition.entities.to_a.select { |e| prop?(e) }
    list = list.sort_by { |e| e.name.to_s[/\d+/].to_i }.map { |e| read(e, tr) }.compact
    if list.empty?
      model.abort_operation
      return UI.messagebox('Không đọc được hình cây chống. Chụp Outliner gửi Claude.')
    end
    studs = scan(all.definition.entities, all.transformation, { dung: [], ngang: [], xien: [] })[:dung]
    rail = g.definition.entities.to_a.find { |e| group?(e) && !e.hidden? && e.name.to_s == 'Thanh noi chan' }
    segs = rail ? rail.definition.entities.to_a.select { |e| group?(e) && !e.hidden? }.map { |e| mean(points(e, tr * rail.transformation * e.transformation)) } : []
    mat = model.materials['Go khung']
    sack = model.materials['Bao cat']
    run = [0.0]
    list.each_cons(2) { |a, b| run << run.last + Math.hypot(b[:wall].x - a[:wall].x, b[:wall].y - a[:wall].y) }

    # ẩn cây cũ TRƯỚC khi bắn tia để tia không chạm vào chúng
    list.each { |p| p[:one].hidden = true }
    rail.hidden = true if rail
    inv = tr.inverse
    missed = 0
    pins = []
    list.each_with_index do |p, k|
      near = studs.min_by { |q| Math.hypot(center(q)[0] - p[:wall].x, center(q)[1] - p[:wall].y) }
      near = nil if near && Math.hypot(center(near)[0] - p[:wall].x, center(near)[1] - p[:wall].y) > p[:s] * 4
      tall = near ? near.map(&:z).max - near.map(&:z).min : p[:h] / 0.85
      t = run.last > 0 ? run[k] / run.last : 0
      h = tall * height(h0, h1, t) / 100.0
      edge = rim(model, p)
      reach = edge ? edge + gap.mm : Math.hypot(p[:foot].x - p[:wall].x, p[:foot].y - p[:wall].y)
      missed += 1 unless edge
      reach = [reach, p[:s] * 3].max

      n = p[:n].transform(inv)
      wall = Geom::Point3d.new(p[:wall].x, p[:wall].y, p[:foot].z + h).transform(inv)
      floor = wall.z - h
      foot = Geom::Point3d.new(wall.x + n.x * reach, wall.y + n.y * reach, floor)
      one = g.entities.add_group
      one.name = p[:one].name
      p[:one].name = "#{one.name} (cu)"
      s = p[:s]
      bar(one.entities, wall, foot, s, [wall, n], [foot, up], mat)
      truss(one.entities, { x: wall.x, y: wall.y, n: n, floor: floor }, h, reach, s, mat) if p[:truss]
      pin = Geom::Point3d.new(foot.x - n.x * s * 1.5, foot.y - n.y * s * 1.5, floor + s * 1.05)
      bag(one.entities, Geom::Point3d.new(pin.x, pin.y, pin.z + s * 0.35), s * 2, sack) if p[:bag] && sack
      old = Geom::Point3d.new(p[:foot].x - p[:n].x * p[:s] * 1.5, p[:foot].y - p[:n].y * p[:s] * 1.5, p[:foot].z)
      pins << [pin, old, s]
    end
    # chỉ nối lại những đoạn thanh chân còn tồn tại
    links = pins.each_cons(2).select do |(_, a, s), (_, b, _)|
      segs.any? { |m| Math.hypot(m.x - (a.x + b.x) / 2, m.y - (a.y + b.y) / 2) < s * 4 }
    end
    unless links.empty?
      r = g.entities.add_group
      r.name = 'Thanh noi chan'
      links.each do |(a, _, s), (b, _, _)|
        v = (b - a).normalize
        bar(r.entities, a, b, s * 0.7, [a, v], [b, v], mat)
      end
    end
    model.commit_operation
    note = missed > 0 ? "\n#{missed} cây không thấy mép đế nên giữ chân ở chỗ cũ." : ''
    model.active_view.zoom([all])
    UI.messagebox("Đã dựng phương án mới kế bên, #{list.size} cây chống.#{note}\nChưa vừa ý thì Ctrl+Z.")
  end
end

PhucChongMoi.start
