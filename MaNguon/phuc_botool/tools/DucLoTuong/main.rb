# encoding: UTF-8
# @name: Đục lỗ tường cong
# @group: Mô hình
# @desc: Vẽ một mặt phẳng (chữ nhật, tròn...) trước tường rồi chọn mặt đó và bấm: đục xuyên tường cong hoặc phẳng theo hình vẽ, dựng luôn má lỗ.
# @version: 1.0.0
# @date: 2026-12-12
# @icon: layers
# @module: PhucBoTool::DucLoTuong

module PhucBoTool
  module DucLoTuong
    DAY_MAX = 1000 / 25.4 # các lớp cách nhau quá 1 m coi là tường bên kia, không đục
    DU = 20 / 25.4        # phần dư của dao cắt trước và sau tường
    SAI = 0.005           # sai số (inch)

    # ---------- Phần tính toán (Ruby thuần) ----------
    def self.sub(a, b)
      [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
    end

    def self.dot(a, b)
      a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
    end

    def self.cross(a, b)
      [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    end

    def self.unit(a)
      l = Math.sqrt(dot(a, a))
      [a[0] / l, a[1] / l, a[2] / l]
    end

    # Hệ toạ độ của mặt vẽ: u, v nằm trong mặt, n là hướng đục.
    def self.basis(origin, normal)
      n = unit(normal)
      u = unit(cross(n, n[2].abs < 0.9 ? [0, 0, 1] : [1, 0, 0]))
      { o: origin, u: u, v: cross(n, u), n: n }
    end

    def self.proj(b, p)
      d = sub(p, b[:o])
      [dot(d, b[:u]), dot(d, b[:v]), dot(d, b[:n])]
    end

    def self.unproj(b, u, v, t)
      (0..2).map { |i| b[:o][i] + b[:u][i] * u + b[:v][i] * v + b[:n][i] * t }
    end

    def self.seg_dist(p, a, b)
      dx = b[0] - a[0]
      dy = b[1] - a[1]
      l2 = dx * dx + dy * dy
      k = l2 > 0 ? (((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2).clamp(0.0, 1.0) : 0.0
      Math.hypot(p[0] - a[0] - k * dx, p[1] - a[1] - k * dy)
    end

    def self.on_edge?(p, poly, tol = SAI)
      poly.each_index.any? { |i| seg_dist(p, poly[i - 1], poly[i]) <= tol }
    end

    def self.inside?(p, poly)
      inside = false
      poly.each_index do |i|
        a = poly[i - 1]
        b = poly[i]
        next if (a[1] > p[1]) == (b[1] > p[1])
        inside = !inside if p[0] < a[0] + (p[1] - a[1]) * (b[0] - a[0]) / (b[1] - a[1])
      end
      inside
    end

    # các điểm dò trong hình vẽ: lưới đều + gần góc
    def self.samples(poly)
      xs = poly.map { |p| p[0] }
      ys = poly.map { |p| p[1] }
      cx = xs.sum / xs.size
      cy = ys.sum / ys.size
      pts = poly.map { |p| [p[0] + (cx - p[0]) * 0.002, p[1] + (cy - p[1]) * 0.002] }
      12.times do |i|
        12.times do |j|
          q = [xs.min + (xs.max - xs.min) * (i + 0.5) / 12, ys.min + (ys.max - ys.min) * (j + 0.5) / 12]
          pts << q if inside?(q, poly)
        end
      end
      pts
    end

    # tri: 3 điểm đã đổi sang [u, v, t]. Trả về t nơi tia qua (x, y) cắt tam giác, hoặc nil.
    def self.hit(tri, x, y)
      a, b, c = tri
      det = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
      return nil if det.abs < 1e-9 # mặt song song hướng đục
      l1 = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / det
      l2 = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / det
      l3 = 1.0 - l1 - l2
      return nil if l1 < -1e-9 || l2 < -1e-9 || l3 < -1e-9
      l1 * a[2] + l2 * b[2] + l3 * c[2]
    end

    # tris: [[khoá vật, tam giác uvt]]. Trả về [t gần, t xa, các khoá vật bị đục] của bức tường gần mặt vẽ nhất.
    def self.wall_range(tris, pts)
      groups = []
      pts.each do |x, y|
        hits = tris.map { |key, tri| (t = hit(tri, x, y)) && [t, key] }.compact.sort_by(&:first)
        groups.concat(hits.slice_when { |a, b| b[0] - a[0] > DAY_MAX }.to_a)
      end
      return nil if groups.empty?
      gap = ->(g) { g[0][0] > 0 ? g[0][0] : (g[-1][0] < 0 ? -g[-1][0] : 0.0) }
      near = groups.min_by { |g| gap.call(g) }
      best = gap.call(near)
      front = near[0][0] + near[-1][0] > 0
      # chỉ lấy một phía của mặt vẽ, không đục sang tường đối diện
      lo = groups.select { |g| gap.call(g) <= best + DAY_MAX && (gap.call(g) == 0 || (g[0][0] + g[-1][0] > 0) == front) }
      [lo.map { |g| g[0][0] }.min, lo.map { |g| g[-1][0] }.max, lo.flat_map { |g| g.map(&:last) }.uniq]
    end

    # segs: các cạnh viền lỗ [[u,v,t],[u,v,t]]. Với mỗi cạnh của hình vẽ, ghép viền ngoài và viền trong thành mặt má lỗ.
    def self.reveals(segs, poly)
      out = []
      poly.each_index do |i|
        a = poly[i - 1]
        b = poly[i]
        mine = segs.select do |s|
          s.all? { |p| seg_dist(p, a, b) <= SAI } && Math.hypot(s[1][0] - s[0][0], s[1][1] - s[0][1]) > SAI
        end
        chains = connected(mine).map do |c|
          pts = c.flatten(1).uniq { |p| p.map { |x| x.round(3) } }
          pts.sort_by { |p| (p[0] - a[0]) * (b[0] - a[0]) + (p[1] - a[1]) * (b[1] - a[1]) }
        end
        chains.sort_by { |c| c.sum { |p| p[2] } / c.size }.each_slice(2) do |near, far|
          out << near + far.reverse if far
        end
      end
      out
    end

    def self.connected(segs)
      key = ->(p) { p.map { |x| x.round(3) } }
      left = segs.dup
      groups = []
      until left.empty?
        g = [left.pop]
        seen = g[0].map(&key)
        loop do
          more, left = left.partition { |s| s.any? { |p| seen.include?(key.call(p)) } }
          break if more.empty?
          g.concat(more)
          seen.concat(more.flatten(1).map(&key))
        end
        groups << g
      end
      groups
    end

    # ---------- Phần SketchUp ----------
    def self.instance?(e)
      e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
    end

    def self.seen?(e)
      !e.hidden? && e.layer.visible?
    end

    def self.uvt(b, tr, p)
      proj(b, p.transform(tr).to_a.map(&:to_f))
    end

    # vật có nằm trên đường đục không (so hộp bao trên mặt vẽ)
    def self.near?(e, tr, b, box)
      bb = e.definition.bounds
      cs = (0..7).map { |i| uvt(b, tr * e.transformation, bb.corner(i)) }
      (0..1).all? { |k| cs.map { |c| c[k] }.min <= box[k][1] && cs.map { |c| c[k] }.max >= box[k][0] }
    end

    # gom tam giác của mọi mặt nhìn thấy; khoá = đường dẫn group/component chứa mặt
    def self.gather(list, tr, path, b, box, skip, out)
      list.each do |e|
        next unless e.is_a?(Sketchup::Face) || instance?(e)
        next unless seen?(e)
        if instance?(e)
          next if e.locked? || !near?(e, tr, b, box)
          gather(e.definition.entities, tr * e.transformation, path + [e], b, box, skip, out)
        elsif e != skip
          m = e.mesh(0)
          pts = m.points.map { |p| uvt(b, tr, p) }
          m.polygons.each do |poly|
            tri = poly.map { |i| pts[i.abs - 1] }
            next if (0..1).any? { |k| tri.all? { |p| p[k] < box[k][0] } || tri.all? { |p| p[k] > box[k][1] } }
            out << [path, tri]
          end
        end
      end
      out
    end

    # một điểm chắc chắn nằm trong mặt: trọng tâm tam giác lớn nhất
    def self.inner_point(face)
      m = face.mesh(0)
      tri = m.polygons.map { |p| p.map { |i| m.points[i.abs - 1].to_a.map(&:to_f) } }
                      .max_by { |a, b, c| n = cross(sub(b, a), sub(c, a)); dot(n, n) }
      (0..2).map { |k| (tri[0][k] + tri[1][k] + tri[2][k]) / 3.0 }
    end

    def self.cut(model, ents, tr, b, poly, t0, t1, skip)
      inv = tr.inverse
      local = ->(u, v, t) { Geom::Point3d.new(*unproj(b, u, v, t)).transform(inv) }
      to_uvt = ->(p) { proj(b, p.transform(tr).to_a.map(&:to_f)) }

      knife = ents.add_group
      poly.each_index do |i|
        p = poly[i - 1]
        q = poly[i]
        knife.entities.add_face(local.call(p[0], p[1], t0), local.call(q[0], q[1], t0),
                                local.call(q[0], q[1], t1), local.call(p[0], p[1], t1))
      end
      same = Geom::Transformation.new
      ents.intersect_with(false, same, ents, same, false, [knife])
      knife.erase!

      gone = []
      ents.grep(Sketchup::Face).each do |f|
        next if f == skip || f.hidden?
        c = to_uvt.call(Geom::Point3d.new(*inner_point(f)))
        next unless c[2] > t0 && c[2] < t1 && inside?(c, poly) && !on_edge?(c, poly)
        ok = f.vertices.all? { |vt| p = to_uvt.call(vt.position); inside?(p, poly) || on_edge?(p, poly, 0.01) }
        raise 'Có mặt không tách được theo hình vẽ (thử dời hoặc nới hình vẽ một chút).' unless ok
        gone << f
      end
      return [0, 0] if gone.empty?

      look = [gone[0].material, gone[0].back_material]
      edges = gone.flat_map(&:edges).uniq
      ents.erase_entities(gone)
      orphan, border = edges.select(&:valid?).partition { |e| e.faces.empty? }
      ents.erase_entities(orphan) unless orphan.empty?

      segs = border.map { |e| [to_uvt.call(e.start.position), to_uvt.call(e.end.position)] }
      cx = poly.sum { |p| p[0] } / poly.size
      cy = poly.sum { |p| p[1] } / poly.size
      made = reveals(segs, poly).count do |pts|
        f = ents.add_face(pts.map { |u, v, t| local.call(u, v, t) })
        next false unless f
        mid = pts.sum { |p| p[2] } / pts.size
        inward = local.call(cx, cy, mid) - f.vertices[0].position
        f.reverse! if f.normal % inward < 0
        f.material = look[0] if look[0]
        f.back_material = look[1] if look[1]
        true
      end
      [gone.size, made]
    end

    def self.show
      model = Sketchup.active_model
      sel = model.selection.to_a
      faces = sel.grep(Sketchup::Face)
      if faces.size != 1
        UI.messagebox("Vẽ một mặt phẳng (chữ nhật, tròn...) trước tường, bấm chọn ĐÚNG MỘT mặt đó (có thể giữ Ctrl chọn thêm tường), rồi bấm tool.\nĐang chọn #{faces.size} mặt.")
        return
      end
      face = faces[0]
      root = Geom::Transformation.new
      loop_pts = face.outer_loop.vertices.map { |v| v.position.to_a.map(&:to_f) }
      b = basis(loop_pts[0], face.normal.to_a.map(&:to_f))
      poly = loop_pts.map { |p| proj(b, p)[0, 2] }
      box = (0..1).map { |k| v = poly.map { |p| p[k] }; [v.min, v.max] }

      walls = sel.select { |e| instance?(e) }
      list = walls.empty? ? model.active_entities.to_a : walls
      Sketchup.status_text = 'Đục lỗ: đang dò tường...'
      tris = gather(list, root, [], b, box, face, [])
      found = wall_range(tris, samples(poly))
      unless found
        UI.messagebox('Không thấy tường nào nằm thẳng trước hoặc sau hình vẽ. Hình vẽ phải đối diện tường.')
        return
      end
      t_near, t_far, paths = found

      done = 0
      made = 0
      open = false
      begin
        model.start_operation('Đục lỗ tường', true)
        open = true
        # nhớ đường đi bằng vị trí + tên, vì sau khi tách riêng group cha thì các vật con là đối tượng mới
        marks = paths.map { |path| path.map { |i| [i.transformation.to_a, i.name] } }
        marks.each do |path|
          tr = root
          ents = model.active_entities
          path.each do |matrix, name|
            inst = ents.to_a.find { |e| instance?(e) && e.name == name && e.transformation.to_a == matrix }
            raise 'Không tìm lại được group tường.' unless inst
            # tách riêng để các bản copy khác không bị đục theo
            inst.make_unique if inst.definition.count_used_instances > 1
            tr *= inst.transformation
            ents = inst.definition.entities
          end
          g, r = cut(model, ents, tr, b, poly, t_near - DU, t_far + DU, face)
          done += g
          made += r
        end
        raise 'Không đục được mặt nào.' if done.zero?
        face.edges.each { |e| e.hidden = true if e.faces.size == 1 }
        face.hidden = true
        model.commit_operation
        open = false
      rescue StandardError => e
        model.abort_operation if open
        UI.messagebox("Chưa đục được, mô hình giữ nguyên.\n#{e.message}")
        return
      end
      msg = "Đã đục tường: bỏ #{done} mảnh mặt, dựng #{made} má lỗ, tường dày khoảng #{((t_far - t_near) * 25.4).round} mm."
      msg += ' Tường chỉ có một lớp mặt nên không có má lỗ.' if made.zero?
      Sketchup.status_text = msg
      puts msg
      UI.messagebox(msg + "\nHình vẽ đã được ẩn (không xoá).")
    end
  end
end
