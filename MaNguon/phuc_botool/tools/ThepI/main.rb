# encoding: UTF-8
# @name: Thép I, thép hộp
# @keywords: sắt hộp, thép hộp, sắt i, giàn, đổi tiết diện
# @group: Mô hình
# @desc: Thay thanh giàn bằng thép I, hoặc đổi các thanh thép I đã dựng thành thép hộp. Bản cũ chỉ ẩn.
# @version: 1.1.0
# @date: 2026-12-30
# @icon: layers
# @module: PhucBoTool::ThepI
# Nhận cả thanh có bề dày (hộp, khung liền khối) lẫn giàn dựng bằng dải phẳng / đường nét.
module PhucBoTool
  module ThepI
    MM = 1.0 / 25.4 unless defined?(MM)

    # ---------- Toán thuần (2D trong mặt phẳng giàn) ----------
    def self.sub(a, b)
      a.zip(b).map { |x, y| x - y }
    end

    def self.add(a, b, k = 1.0)
      a.zip(b).map { |x, y| x + y * k }
    end

    def self.dot(a, b)
      a.zip(b).inject(0.0) { |s, (x, y)| s + x * y }
    end

    def self.len(a)
      Math.sqrt(dot(a, a))
    end

    def self.unit(a)
      l = len(a)
      a.map { |x| x / l }
    end

    def self.cross(a, b)
      [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    end

    # Mặt phẳng giàn: N là hướng giàn mỏng nhất, U là hướng có tổng chiều dài cạnh lớn nhất (thanh cánh).
    def self.frame(segs)
      groups = []
      segs.each do |a, b|
        d = sub(b, a)
        l = len(d)
        next if l < 1e-6
        d = unit(d)
        g = groups.find { |x| dot(x[0], d).abs > 0.99995 }
        g ? g[1] += l : groups << [d, l]
      end
      top = groups.sort_by { |g| -g[1] }.first(30).map { |g| g[0] }
      pts = segs.flatten(1).uniq
      spread = lambda { |n| lo, hi = pts.map { |q| dot(q, n) }.minmax; hi - lo }
      normals = top.combination(2).map { |a, b| cross(a, b) }.select { |c| len(c) > 0.2 }.map { |c| unit(c) }
      n = normals.min_by { |c| spread.call(c) }
      n ||= unit(cross(top[0], [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]].min_by { |e| dot(e, top[0]).abs }))
      main = top.find { |d| dot(d, n).abs < 0.05 } || top[0]
      u = unit(add(main, n, -dot(main, n)))
      v = cross(n, u)
      lo, hi = pts.map { |q| dot(q, n) }.minmax
      [add([0.0, 0.0, 0.0], n, (lo + hi) / 2), u, v, n]
    end

    # Gom các cạnh 2D thành đường thẳng: [hướng, độ lệch, t0, t1]
    def self.lines(segs2, tol)
      dirs = []
      raw = []
      segs2.each do |a, b|
        d = sub(b, a)
        next if len(d) < tol * 4
        d = unit(d)
        d = d.map { |x| -x } if d[0] < -1e-9 || (d[0].abs <= 1e-9 && d[1] < 0)
        k = dirs.index { |e| (e[0] * d[1] - e[1] * d[0]).abs < 0.006 && dot(e, d) > 0 }
        k ||= (dirs << d).size - 1
        e = dirs[k]
        t = [dot(a, e), dot(b, e)].sort
        raw << [k, dot(a, [-e[1], e[0]]), t[0], t[1]]
      end
      out = []
      raw.group_by { |r| r[0] }.each do |k, rs|
        rs.sort_by { |r| r[1] }.chunk_while { |x, y| y[1] - x[1] < tol }.each do |same|
          off = same.inject(0.0) { |s, r| s + r[1] } / same.size
          same.sort_by { |r| r[2] }.each do |r|
            last = out.last
            if last && last[0] == dirs[k] && last[1] == off && r[2] <= last[3] + tol
              last[3] = [last[3], r[3]].max
            else
              out << [dirs[k], off, r[2], r[3]]
            end
          end
        end
      end
      out
    end

    # Trục thanh = đường giữa hai cạnh song song gần nhau.
    def self.axes(segs2, tol)
      ls = lines(segs2, tol)
      near = []
      ls.each do |a|
        best = nil
        ls.each do |b|
          next if a.equal?(b) || a[0] != b[0]
          s = (a[1] - b[1]).abs
          ov = [a[3], b[3]].min - [a[2], b[2]].max
          next if s < tol || ov < 2 * s
          best = [s, a, b] if !best || s < best[0]
        end
        near << best if best
      end
      return [[], 0.0] if near.empty?
      by_s = near.sort_by { |c| c[0] }
      total = near.inject(0.0) { |sum, c| sum + c[1][3] - c[1][2] }
      acc = 0.0
      w = by_s.find { |c| (acc += c[1][3] - c[1][2]) >= total / 2 }[0]
      strips = near.select { |c| c[0] <= w * 1.6 }.map do |_, a, b|
        [a[0], (a[1] + b[1]) / 2, [a[2], b[2]].max, [a[3], b[3]].min]
      end
      merged = []
      strips.group_by { |r| r[0] }.each_value do |rs|
        rs.sort_by { |r| r[1] }.chunk_while { |x, y| y[1] - x[1] < w * 0.5 }.each do |same|
          cur = nil
          same.sort_by { |r| r[2] }.each do |r|
            if cur && r[2] <= cur[3] + w * 3
              cur[3] = [cur[3], r[3]].max
            else
              merged << (cur = r.dup)
            end
          end
        end
      end
      ax = merged.map do |d, off, t0, t1|
        m = [-d[1], d[0]]
        { a: add(add([0.0, 0.0], m, off), d, t0), b: add(add([0.0, 0.0], m, off), d, t1) }
      end
      [ax.select { |m| len(sub(m[:b], m[:a])) > w * 3 }, w]
    end

    def self.line_axes(segs2, tol)
      lines(segs2, tol).map do |d, off, t0, t1|
        m = [-d[1], d[0]]
        { a: add(add([0.0, 0.0], m, off), d, t0), b: add(add([0.0, 0.0], m, off), d, t1) }
      end.select { |m| len(sub(m[:b], m[:a])) > 200 * MM }
    end

    # Không có mặt nào nhìn thẳng vào mặt giàn = thanh không có bề dày trong mặt giàn.
    def self.flat?(areas, n)
      total = areas.inject(0.0) { |s, a| s + len(a) }
      front = areas.select { |a| len(a) > 0 && dot(a, n).abs > len(a) * 0.9 }.inject(0.0) { |s, a| s + len(a) }
      front <= total * 0.05
    end

    # Phân hạng (0 cánh, 1 đứng, 2 xiên) và kéo đầu thanh về đúng nút.
    def self.joints(ax, w)
      longest = ax.map { |m| len(sub(m[:b], m[:a])) }.max
      ax.each do |m|
        d = unit(sub(m[:b], m[:a]))
        l = len(sub(m[:b], m[:a]))
        m[:rank] = d[1].abs < 0.09 && l > longest * 0.5 ? 0 : (d[0].abs < 0.09 ? 1 : 2)
      end
      old = ax.map { |m| [m[:a], m[:b]] }
      ax.each_with_index do |m, i|
        d = unit(sub(old[i][1], old[i][0]))
        [:a, :b].each do |k|
          e = m[k]
          hits = []
          old.each_with_index do |(p, q), j|
            next if i == j
            f = unit(sub(q, p))
            den = d[0] * f[1] - d[1] * f[0]
            next if den.abs < 0.15
            r = sub(p, e)
            t = (r[0] * f[1] - r[1] * f[0]) / den
            x = add(e, d, t)
            s = dot(sub(x, p), f)
            hits << [ax[j][:rank], t.abs, x] if t.abs < w * 4 && s > -w * 4 && s < len(sub(q, p)) + w * 4
          end
          best = hits.min_by { |rank, t, _| [rank, t] }
          m[k] = best[2] if best
        end
      end
      ax
    end

    # Mặt cắt đầu thanh: t = k0 + k1 * p (p = khoảng lệch ngang trong mặt giàn).
    def self.cuts(ax, i, k, hp)
      m = ax[i]
      d = unit(sub(m[:b], m[:a]))
      side = [-d[1], d[0]]
      e = m[k]
      far = m[k == :a ? :b : :a]
      planes = []
      extend_by = 0.0
      ax.each_with_index do |o, j|
        next if i == j
        f = unit(sub(o[:b], o[:a]))
        n = [-f[1], f[0]]
        s = dot(sub(e, o[:a]), f)
        next if dot(sub(e, o[:a]), n).abs > hp * 0.75 || s < -hp || s > len(sub(o[:b], o[:a])) + hp
        if o[:rank] < m[:rank]
          sg = dot(sub(far, o[:a]), n) > 0 ? 1 : -1
          den = sg * dot(n, d)
          next if den.abs < 0.2
          planes << [(hp / 2 - sg * dot(n, sub(m[:a], o[:a]))) / den, -sg * dot(n, side) / den]
        elsif m[:rank] == 0 && o[:rank] > 0
          extend_by = hp / 2
        end
      end
      return planes unless planes.empty?
      l = len(sub(m[:b], m[:a]))
      [[k == :a ? -extend_by : l + extend_by, 0.0]]
    end

    # Tiết diện I trong toạ độ (p, q): p trong mặt giàn, q vuông góc mặt giàn.
    def self.profile(h, b, tw, tf, rot)
      y = h / 2.0
      x = b / 2.0
      c = tw / 2.0
      z = y - tf
      outline = [[y, -x], [y, x], [z, x], [z, c], [-z, c], [-z, x], [-y, x], [-y, -x], [-z, -x], [-z, -c], [z, -c], [z, -x]]
      parts = [[[y, -x], [y, x], [z, x], [z, c], [z, -c], [z, -x]],
               [[z, -c], [z, c], [-z, c], [-z, -c]],
               [[-z, c], [-z, x], [-y, x], [-y, -x], [-z, -x], [-z, -c]]]
      return [outline, parts] unless rot
      swap = lambda { |poly| poly.map { |a, o| [o, a] } }
      [swap.call(outline), parts.map { |part| swap.call(part) }]
    end

    def self.split_edges(poly, at)
      out = []
      poly.each_with_index do |a, i|
        b = poly[(i + 1) % poly.size]
        out << a
        mids = at.select { |c| (a[0] - c) * (b[0] - c) < -1e-12 }.map { |c| (c - a[0]) / (b[0] - a[0]) }
        mids.sort.each { |t| out << [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] }
      end
      out
    end

    def self.half(poly, c, sg)
      split_edges(poly, [c]).select { |p, _| sg * (p - c) >= -1e-9 }
    end

    # Các mặt của một thanh, điểm dạng (t, p, q). nil nếu thanh quá ngắn.
    def self.member_faces(prof, start, stop)
      outline, parts = prof
      lo, hi = outline.map { |p, _| p }.minmax
      brk = []
      [start, stop].each do |pl|
        pl.combination(2) do |(a0, a1), (b0, b1)|
          next if (a1 - b1).abs < 1e-9
          c = (b0 - a0) / (a1 - b1)
          brk << c if c > lo + 1e-6 && c < hi - 1e-6
        end
      end
      t0 = lambda { |p| start.map { |k0, k1| k0 + k1 * p }.max }
      t1 = lambda { |p| stop.map { |k0, k1| k0 + k1 * p }.min }
      ring = split_edges(outline, brk)
      return nil if ring.any? { |p, _| t1.call(p) - t0.call(p) < 1.0 * MM }
      faces = []
      ring.each_with_index do |a, i|
        b = ring[(i + 1) % ring.size]
        faces << [[t0.call(a[0]), *a], [t0.call(b[0]), *b], [t1.call(b[0]), *b], [t1.call(a[0]), *a]]
      end
      caps = parts
      brk.each { |c| caps = caps.flat_map { |part| [half(part, c, 1), half(part, c, -1)] }.select { |part| part.size > 2 && part.map { |p, _| p }.uniq.size > 1 } }
      caps.each do |part|
        faces << part.map { |p, q| [t0.call(p), p, q] }.reverse
        faces << part.map { |p, q| [t1.call(p), p, q] }
      end
      faces
    end

    # segs: cạnh 3D [[p, q]...], areas: vectơ diện tích các mặt. mode: 0 tự, 1 H trong mặt giàn, 2 H ngang giàn.
    # Trả về [danh sách thanh {faces, len, rank}, số thanh bỏ]
    def self.solve(segs, areas, h, b, tw, tf, mode)
      o, u, v, n = frame(segs)
      segs2 = segs.map { |s| s.map { |p| [dot(sub(p, o), u), dot(sub(p, o), v)] } }
      if flat?(areas, n)
        ax = line_axes(segs2, 1.0 * MM)
        w = 100.0 * MM
      else
        ax, w = axes(segs2, 1.0 * MM)
      end
      return [[], 0] if ax.empty?
      ws = segs.flatten(1).map { |p| dot(p, n) }
      rot = mode == 2 || (mode == 0 && (ws.max - ws.min - h).abs < h * 0.15)
      joints(ax, w)
      hp = rot ? b : h
      prof = profile(h, b, tw, tf, rot)
      out = []
      skip = 0
      ax.each_with_index do |m, i|
        faces = member_faces(prof, cuts(ax, i, :a, hp), cuts(ax, i, :b, hp))
        next skip += 1 unless faces
        d = unit(sub(m[:b], m[:a]))
        side = [-d[1], d[0]]
        pts = faces.map do |f|
          f.map do |t, p, q|
            xy = add(add(m[:a], d, t), side, p)
            add(add(add(o, u, xy[0]), v, xy[1]), n, q)
          end
        end
        ts = faces.flatten(1).map { |t, _, _| t }
        out << { faces: pts, len: ts.max - ts.min, rank: m[:rank] }
      end
      [out, skip]
    end

    # ---------- Phần SketchUp ----------
    def self.collect(list, tr, out, areas)
      list.each do |e|
        if e.is_a?(Sketchup::Face)
          pts = e.outer_loop.vertices.map { |x| (tr * x.position).to_a }
          areas << (1...pts.size - 1).inject([0.0, 0.0, 0.0]) { |s, i| add(s, cross(sub(pts[i], pts[0]), sub(pts[i + 1], pts[0]))) }
        elsif e.is_a?(Sketchup::Edge)
          out << [e.start.position, e.end.position].map { |p| (tr * p).to_a }
        elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
          collect(e.definition.entities, tr * e.transformation, out, areas)
        end
      end
      out
    end

    def self.ask
      keys = ['Cao tiết diện H (mm)', 'Rộng cánh B (mm)', 'Dày bụng (mm)', 'Dày cánh (mm)', 'Chiều H: 0 tự, 1 trong mặt giàn, 2 ngang']
      r = UI.inputbox(keys, [400, 200, 8, 13, 0], 'Thay thanh bằng thép I')
      return nil unless r
      h, b, tw, tf = r[0, 4].map(&:to_f)
      if tw <= 0 || tf <= 0 || tw >= b || 2 * tf >= h
        UI.messagebox('Kích thước tiết diện chưa hợp lý.')
        return nil
      end
      [h * MM, b * MM, tw * MM, tf * MM, r[4].to_i]
    end

    def self.replace(picked)
      model = Sketchup.active_model
      areas = []
      segs = collect(picked, Geom::Transformation.new, [], areas)
      return UI.messagebox('Không thấy cạnh nào trong phần đang chọn.') if segs.size < 4
      size = ask
      return unless size
      members, skip = solve(segs, areas, *size)
      return UI.messagebox('Không dò được thanh nào. Hãy chọn cả giàn (bấm đúp vào group rồi Ctrl+A).') if members.empty?
      if members.size < 3
        ask = "Chỉ dò được #{members.size} thanh. Vẫn thay và ẩn hình cũ?"
        return unless UI.messagebox(ask, MB_YESNO) == IDYES
      end
      model.start_operation('Thay thép I', true)
      begin
        mat = model.materials['Thép I xám trắng'] || model.materials.add('Thép I xám trắng')
        mat.color = Sketchup::Color.new(214, 217, 219)
        all = model.active_entities.add_group
        all.name = 'Giàn thép I'
        members.each do |m|
          g = all.entities.add_group
          g.name = "#{['Cánh', 'Đứng', 'Xiên'][m[:rank]]} - #{(m[:len] / MM).round}"
          m[:faces].each { |f| g.entities.add_face(f.map { |p| Geom::Point3d.new(*p) }) }
          seams = g.entities.grep(Sketchup::Edge).select do |e|
            e.faces.size == 2 && e.faces[0].normal.parallel?(e.faces[1].normal)
          end
          g.entities.erase_entities(seams) unless seams.empty?
          g.material = mat
        end
        picked.each { |e| e.hidden = true if e.valid? && e.respond_to?(:hidden=) }
        model.commit_operation
      rescue StandardError => e
        model.abort_operation
        return UI.messagebox("Lỗi: #{e.message}")
      end
      metres = members.inject(0.0) { |s, m| s + m[:len] / MM } / 1000.0
      msg = "Đã thay #{members.size} thanh, tổng dài #{metres.round(1)} m."
      msg += "\nKhối lượng khoảng #{(metres * 65.5).round} kg (H400x200x8x13: 65,5 kg/m)." if size[0, 4] == [400 * MM, 200 * MM, 8 * MM, 13 * MM]
      msg += "\nBỏ #{skip} thanh quá ngắn." if skip > 0
      UI.messagebox(msg + "\nGiàn cũ đang ẩn (Edit > Unhide để hiện lại).")
    end

    # ---------- Đổi thép I thành thép hộp ----------
    # pts: mọi đỉnh của thanh I; dir: hướng trục; side: pháp tuyến một mặt bên. Hộp lấy đúng 4 cạnh dọc
    # ngoài cùng của thanh I (giữ cao, rộng và vết cắt chéo hai đầu). Trả về danh sách [loại, 4 điểm].
    def self.box_faces(pts, dir, side, wall)
      d = unit(dir)
      q = unit(add(side, d, -dot(side, d)))
      pa = cross(q, d)
      c = pts.map { |x| [dot(x, d), dot(x, pa), dot(x, q)] }
      p0, p1 = c.map { |x| x[1] }.minmax
      q0, q1 = c.map { |x| x[2] }.minmax
      return nil if p1 - p0 <= 2 * wall || q1 - q0 <= 2 * wall
      tol = 0.5 * MM
      corners = [[p0, q0], [p1, q0], [p1, q1], [p0, q1]]
      ends = corners.map do |cp, cq|
        ts = c.select { |_, a, b| (a - cp).abs < tol && (b - cq).abs < tol }.map { |x| x[0] }
        return nil if ts.size < 2
        ts.minmax
      end
      inner = [[p0 + wall, q0 + wall], [p1 - wall, q0 + wall], [p1 - wall, q1 - wall], [p0 + wall, q1 - wall]]
      # vết cắt là mặt phẳng nên chiều dài tại góc trong nội suy từ 3 góc ngoài
      at = lambda do |k, cp, cq|
        ends[0][k] + (ends[1][k] - ends[0][k]) * (cp - p0) / (p1 - p0) + (ends[3][k] - ends[0][k]) * (cq - q0) / (q1 - q0)
      end
      xyz = ->(t, cp, cq) { add(add(add([0.0, 0.0, 0.0], d, t), pa, cp), q, cq) }
      o = [0, 1].map { |k| corners.each_with_index.map { |(cp, cq), i| xyz.call(ends[i][k], cp, cq) } }
      n = [0, 1].map { |k| inner.map { |cp, cq| xyz.call(at.call(k, cp, cq), cp, cq) } }
      faces = []
      4.times do |i|
        j = (i + 1) % 4
        faces << [:outer, [o[0][i], o[0][j], o[1][j], o[1][i]]]
        faces << [:inner, [n[0][i], n[0][j], n[1][j], n[1][i]]]
        faces << [:start, [o[0][i], o[0][j], n[0][j], n[0][i]]]
        faces << [:stop, [o[1][i], o[1][j], n[1][j], n[1][i]]]
      end
      faces
    end

    MEMBER = /\A(Cánh|Đứng|Xiên) - \d+/ unless defined?(MEMBER)

    def self.members_in(model, only_chords)
      lists = [model.entities] + model.definitions.reject(&:image?).map(&:entities)
      lists.flat_map do |ents|
        ents.grep(Sketchup::Group).select do |g|
          !g.hidden? && g.name =~ MEMBER && (!only_chords || g.name.start_with?('Cánh'))
        end
      end
    end

    def self.build_box(old, wall, mat)
      ents = old.definition.entities
      edges = ents.grep(Sketchup::Edge)
      faces = ents.grep(Sketchup::Face)
      return nil if edges.empty? || faces.empty?
      tr = old.transformation
      world = ->(pt) { pt.transform(tr).to_a }
      longest = edges.max_by(&:length)
      dir = sub(world.call(longest.end.position), world.call(longest.start.position))
      d = unit(dir)
      sides = faces.map do |f|
        pts = f.outer_loop.vertices.map { |v| world.call(v.position) }
        area = (1...pts.size - 1).inject([0.0, 0.0, 0.0]) { |s, i| add(s, cross(sub(pts[i], pts[0]), sub(pts[i + 1], pts[0]))) }
        [len(area), area]
      end
      side = sides.select { |l, a| l > 0 && dot(unit(a), d).abs < 0.01 }.max_by { |l, _| l }
      return nil unless side
      pts = edges.flat_map { |e| [e.start, e.end] }.uniq.map { |v| world.call(v.position) }
      list = box_faces(pts, dir, side[1], wall)
      return nil unless list
      g = old.parent.entities.add_group
      g.name = old.name
      mid = list.select { |k, _| k == :outer }.flat_map { |_, f| f }
      mid = mid.inject([0.0, 0.0, 0.0]) { |s, x| add(s, x) }.map { |x| x / mid.size }
      list.each do |kind, corner|
        face = g.entities.add_face(corner.map { |x| Geom::Point3d.new(*x) })
        next unless face
        centre = corner.inject([0.0, 0.0, 0.0]) { |s, x| add(s, x) }.map { |x| x / 4 }
        out = sub(centre, mid)
        out = add(out, d, -dot(out, d)) if kind == :outer || kind == :inner
        out = out.map { |x| -x } if kind == :inner
        out = d.map { |x| kind == :start ? -x : x } if kind == :start || kind == :stop
        face.reverse! if dot(face.normal.to_a, out) < 0
      end
      seams = g.entities.grep(Sketchup::Edge).select do |e|
        e.faces.size == 2 && e.faces[0].normal.parallel?(e.faces[1].normal)
      end
      g.entities.erase_entities(seams) unless seams.empty?
      g.material = old.material || mat
      g
    end

    def self.to_box
      model = Sketchup.active_model
      r = UI.inputbox(['Dày thành hộp (mm)', 'Đổi: 0 tất cả thanh, 1 chỉ thanh cánh (ngang dài)'], [8, 0], 'Đổi thép I thành thép hộp')
      return unless r
      wall = r[0].to_f * MM
      return UI.messagebox('Dày thành phải lớn hơn 0.') unless wall > 0
      old = members_in(model, r[1].to_i == 1)
      return UI.messagebox('Không thấy thanh thép I nào do tool này dựng.') if old.empty?
      model.start_operation('Thép I thành thép hộp', true)
      done = 0
      old.each do |g|
        next unless build_box(g, wall, model.materials['Thép I xám trắng'])
        g.hidden = true
        done += 1
      end
      model.commit_operation
      skip = old.size - done
      UI.messagebox("Đã đổi #{done} thanh sang thép hộp. Thanh I cũ đang ẩn, Ctrl+Z trả lại." + (skip > 0 ? "\n#{skip} thanh không đọc được, giữ nguyên." : ''))
    rescue StandardError => e
      model.abort_operation if model
      UI.messagebox("Lỗi, chưa đổi gì: #{e.message}")
    end

    class Picker
      def activate
        Sketchup.status_text = 'Bấm vào giàn cần thay bằng thép I (Esc để thoát)'
      end

      def onLButtonDown(_flags, x, y, view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        e = ph.best_picked
        return unless e
        list = e.respond_to?(:all_connected) ? e.all_connected : [e]
        view.model.select_tool(nil)
        ThepI.replace(list)
      end
    end

    def self.show
      model = Sketchup.active_model
      unless members_in(model, false).empty?
        answer = UI.messagebox("Mô hình đã có giàn thép I.\nCó: đổi các thanh I thành thép HỘP.\nKhông: thay một giàn khác bằng thép I.", MB_YESNOCANCEL)
        return to_box if answer == IDYES
        return unless answer == IDNO
      end
      sel = model.selection.to_a
      sel.empty? ? model.select_tool(Picker.new) : replace(sel)
    end
  end
end
