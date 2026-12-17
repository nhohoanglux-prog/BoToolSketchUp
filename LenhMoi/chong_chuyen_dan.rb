# encoding: UTF-8
# Cây chống chuyển dần: bấm lần lượt mặt ngoài các thanh đứng rồi Enter.
# Một quy luật: cùng góc, thanh giằng ở 1/3 chiều cao tì, chân ăn theo đế.
# Đế 1: điểm tì nâng đều, vẽ nét mép đế MỚI bao theo chân (không sửa đế cũ).
# Đế 2: bấm nét mép đế, chân đặt cách mép một khoảng đều, điểm tì tự theo.
# Kết quả đặt KẾ BÊN: chép những gì đang chọn sang một bên rồi dựng chống mới; bản gốc giữ nguyên.
# shortcut: nét và mặt rời được chép theo viền ngoài (không giữ lỗ).
# shortcut: sàn lấy theo đáy thanh đứng được bấm; thanh đứng phải chạm sàn.
module PhucChongChuyenDan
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
        ents.add_line(e.start.position, e.end.position)
      when Sketchup::Face
        f = ents.add_face(e.outer_loop.vertices.map(&:position))
        f.material = e.material if f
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
    skipped
  end

  class Tool
    def initialize(src, o, preset = [])
      @preset = preset
      @src = src
      @o = o
      @picks = []
      @segs = []
    end

    def add_edge(edge, tr)
      (edge.curve ? edge.curve.edges : [edge]).each do |e|
        s = [e.start.position.transform(tr), e.end.position.transform(tr)]
        @segs << s unless @segs.include?(s)
      end
    end

    def activate
      @preset.each { |e| add_edge(e, Geom::Transformation.new) if e.valid? } if @preset
      hint
    end

    def resume(view)
      hint
      view.invalidate
    end

    def hint
      base = @o[4] == 2 ? "Bấm NÉT MÉP ĐẾ (đã có #{@segs.size} đoạn) và " : ''
      Sketchup.status_text = "#{base}mặt NGOÀI thanh đứng từ đầu CAO đến đầu THẤP (đã bấm #{@picks.size}). Enter để dựng, Esc để thoát."
    end

    def onLButtonDown(_flags, x, y, view)
      ph = view.pick_helper
      ph.do_pick(x, y)
      face = ph.picked_face
      edge = ph.picked_edge
      if @o[4] == 2 && edge && (!face || face.normal.z.abs > 0.7)
        j = (0...ph.count).find { |k| ph.leaf_at(k) == edge }
        add_edge(edge, j ? ph.transformation_at(j) : Geom::Transformation.new)
        hint
        return view.invalidate
      end
      return UI.beep unless face
      i = (0...ph.count).find { |k| ph.leaf_at(k) == face }
      tr = i ? ph.transformation_at(i) : Geom::Transformation.new
      pts = face.vertices.map { |v| v.position.transform(tr) }
      n = face.normal.transform(tr)
      return UI.beep if n.z.abs > 0.3 * n.length
      n.z = 0
      n.normalize!
      n.reverse! if (view.camera.eye - pts[0]) % n < 0
      zs = pts.map(&:z)
      cx = (pts.map(&:x).min + pts.map(&:x).max) / 2.0
      cy = (pts.map(&:y).min + pts.map(&:y).max) / 2.0
      width = pts.combination(2).map { |a, b| Math.hypot(a.x - b.x, a.y - b.y) }.max
      @picks << { x: cx, y: cy, n: n, floor: zs.min, tall: zs.max - zs.min, width: width }
      hint
      view.invalidate
    end

    def onReturn(view)
      return UI.beep if @picks.empty?
      return UI.messagebox('Chưa bấm nét mép đế.') if @o[4] == 2 && @segs.empty?
      skipped = PhucChongChuyenDan.build(view.model, @picks, @src, @o, @segs)
      view.model.select_tool(nil)
      Sketchup.status_text = "Đã dựng #{@picks.size - skipped} cây chống. Ctrl+Z để hoàn tác."
      UI.messagebox("Bỏ qua #{skipped} thanh: phía trước không thấy mép đế, hoặc đế quá sát tường.") if skipped > 0
    end

    def onCancel(_reason, view)
      view.model.select_tool(nil)
    end

    def draw(view)
      view.drawing_color = 'orange'
      view.line_width = 3
      view.draw(GL_LINES, @segs.flatten(1)) unless @segs.empty?
      @picks.each_with_index do |p, k|
        pt = Geom::Point3d.new(p[:x], p[:y], p[:floor] + p[:tall] * PhucChongChuyenDan.lerp(@o[1], @o[2], k, @picks.size) / 100.0)
        view.draw_points(pt, 12, 2, 'red')
        view.draw_text(view.screen_coords(pt), (k + 1).to_s)
      end
    end
  end

  def self.start
    model = Sketchup.active_model
    return UI.messagebox("Chọn trước những gì muốn chép sang kế bên:\nquét cả phương án, rồi giữ Shift bấm bỏ các cây chống cũ.\nChọn xong chạy lại lệnh.") if model.selection.empty?
    r = UI.inputbox(['Góc so với sàn (độ)', 'Điểm tì cây đầu (% thanh đứng)', 'Điểm tì cây cuối (% thanh đứng)', 'Thanh giằng (1 = có, 0 = không)',
                     'Đế (1 = đế theo chống, 2 = chống theo đế)', 'Chân cách mép đế (% thanh đứng)',
                     'Kiểu (1 = một cây, 2 = khung tam giác)', 'Bao cát (1 = có, 0 = không)'],
                    [60.0, 85.0, 40.0, 1, 1, 10.0, 2, 1], 'Cây chống chuyển dần')
    return unless r
    deg = [[r[0].to_f, 30.0].max, 80.0].min
    h0, h1 = r[1, 2].map { |v| [[v.to_f, 10.0].max, 100.0].min }
    src = model.selection.to_a
    preset = model.selection.to_a.grep(Sketchup::Edge)
    model.selection.clear
    mode = r[4].to_i == 2 ? 2 : 1
    pct = [[r[5].to_f, 0.0].max, 100.0].min
    model.select_tool(Tool.new(src, [deg, h0, h1, r[3].to_i == 1, mode, pct, r[6].to_i == 1 ? 1 : 2, r[7].to_i == 1 && r[6].to_i != 1], mode == 2 ? preset : []))
  end
end

PhucChongChuyenDan.start
