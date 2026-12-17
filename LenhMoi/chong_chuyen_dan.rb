# encoding: UTF-8
# Cây chống chuyển dần: bấm lần lượt mặt ngoài các thanh đứng rồi Enter.
# Một quy luật: cùng góc, điểm tì nâng đều theo thứ tự bấm, thanh giằng ở 1/3 chiều cao tì.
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

  def self.build(model, picks, old, o)
    deg, h0, h1, tie = o
    model.start_operation('Cây chống chuyển dần', true)
    old.each { |e| e.hidden = true if e.valid? }
    mat = model.materials['Go khung']
    unless mat
      mat = model.materials.add('Go khung')
      mat.color = Sketchup::Color.new(222, 184, 135)
    end
    g = model.active_entities.add_group
    g.name = 'Chong chuyen dan'
    picks.each_with_index do |p, k|
      h = p[:tall] * lerp(h0, h1, k, picks.size) / 100.0
      s = p[:width] * 0.8
      n = p[:n]
      wall = Geom::Point3d.new(p[:x], p[:y], p[:floor] + h)
      reach = h / Math.tan(deg * Math::PI / 180)
      foot = Geom::Point3d.new(wall.x + n.x * reach, wall.y + n.y * reach, p[:floor])
      bar(g.entities, wall, foot, s, [wall, n], [foot, up], mat)
      next unless tie
      a = Geom::Point3d.new(p[:x], p[:y], p[:floor] + h / 3.0)
      b = Geom::Point3d.new(a.x + n.x * reach * 2 / 3.0, a.y + n.y * reach * 2 / 3.0, a.z)
      bar(g.entities, a, b, s * 0.7, [a, n], [b, n], mat)
    end
    model.commit_operation
  end

  class Tool
    def initialize(old, o)
      @old = old
      @o = o
      @picks = []
    end

    def activate
      hint
    end

    def resume(view)
      hint
      view.invalidate
    end

    def hint
      Sketchup.status_text = "Đã bấm #{@picks.size} thanh. Bấm mặt NGOÀI thanh đứng theo thứ tự thấp → cao, Enter để dựng, Esc để thoát."
    end

    def onLButtonDown(_flags, x, y, view)
      ph = view.pick_helper
      ph.do_pick(x, y)
      face = ph.picked_face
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
      PhucChongChuyenDan.build(view.model, @picks, @old, @o)
      view.model.select_tool(nil)
      Sketchup.status_text = "Đã dựng #{@picks.size} cây chống. Ctrl+Z để hoàn tác."
    end

    def onCancel(_reason, view)
      view.model.select_tool(nil)
    end

    def draw(view)
      @picks.each_with_index do |p, k|
        pt = Geom::Point3d.new(p[:x], p[:y], p[:floor] + p[:tall] * PhucChongChuyenDan.lerp(@o[1], @o[2], k, @picks.size) / 100.0)
        view.draw_points(pt, 12, 2, 'red')
        view.draw_text(view.screen_coords(pt), (k + 1).to_s)
      end
    end
  end

  def self.start
    model = Sketchup.active_model
    r = UI.inputbox(['Góc so với sàn (độ)', 'Điểm tì cây đầu (% thanh đứng)', 'Điểm tì cây cuối (% thanh đứng)', 'Thanh giằng (1 = có, 0 = không)'],
                    [60.0, 45.0, 100.0, 1], 'Cây chống chuyển dần')
    return unless r
    deg = [[r[0].to_f, 30.0].max, 80.0].min
    h0, h1 = r[1, 2].map { |v| [[v.to_f, 10.0].max, 100.0].min }
    old = model.selection.to_a.grep(Sketchup::Group) + model.selection.to_a.grep(Sketchup::ComponentInstance)
    model.selection.clear
    model.select_tool(Tool.new(old, [deg, h0, h1, r[3].to_i == 1]))
  end
end

PhucChongChuyenDan.start
