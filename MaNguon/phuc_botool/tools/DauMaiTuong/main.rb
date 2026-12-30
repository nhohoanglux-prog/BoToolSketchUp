# encoding: UTF-8
# @name: Đánh dấu mái lên tường
# @group: Mô hình
# @desc: Bấm vào một mặt tường, cạnh mái được chiếu ngang sang đúng mặt đó thành nét đỏ, ghi cao độ (Enter: tự tìm chỗ mái chạm tường). Không sửa tường, mái.
# @keywords: chiếu mái, dấu mái, cạnh mái, giao mái tường, cao độ mái, vạch tường, roof wall mark
# @version: 1.1.0
# @date: 2026-12-30
# @icon: ruler
# @module: PhucBoTool::DauMaiTuong

module PhucBoTool
  module DauMaiTuong
    DICT = 'PhucDauMai' unless defined?(DICT)
    MM = 1.0 / 25.4 unless defined?(MM)

    # Ngưỡng nhận dạng (hàm, không phải hằng số, để cập nhật nóng không giữ bản cũ). Đơn vị mm.
    def self.min_wall_h; 300.0; end      # mặt đứng thấp hơn: không coi là tường
    def self.min_wall_w; 400.0; end      # mặt đứng hẹp hơn: đầu tường, cạnh tấm
    def self.min_roof_m2; 1.0; end       # mặt dốc nhỏ hơn: không coi là mái
    def self.min_len; 50.0; end          # đoạn dấu ngắn hơn: bỏ

    # ---------- phần tính thuần Ruby (điểm [x,y,z] theo inch), thử được ngoài SketchUp ----------
    def self.sub(a, b); [a[0] - b[0], a[1] - b[1], a[2] - b[2]]; end
    def self.add(a, b); [a[0] + b[0], a[1] + b[1], a[2] + b[2]]; end
    def self.mul(a, k); [a[0] * k, a[1] * k, a[2] * k]; end
    def self.dot(a, b); a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; end
    def self.cross(a, b); [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]; end
    def self.len(a); Math.sqrt(dot(a, a)); end

    # Pháp tuyến đơn vị của đa giác (Newell); nil nếu suy biến.
    def self.normal(pts)
      n = [0.0, 0.0, 0.0]
      pts.each_with_index do |p, i|
        q = pts[(i + 1) % pts.size]
        n[0] += (p[1] - q[1]) * (p[2] + q[2])
        n[1] += (p[2] - q[2]) * (p[0] + q[0])
        n[2] += (p[0] - q[0]) * (p[1] + q[1])
      end
      l = len(n)
      l < 1e-9 ? nil : mul(n, 1.0 / l)
    end

    def self.area(pts)
      s = [0.0, 0.0, 0.0]
      pts.each_with_index { |p, i| s = add(s, cross(p, pts[(i + 1) % pts.size])) }
      n = normal(pts)
      n ? dot(s, n).abs / 2.0 : 0.0
    end

    # :wall (mặt đứng), :roof (mặt dốc 1°..75°, thêm mặt bằng nếu flat) hoặc nil.
    def self.kind(n, flat = false)
      nz = n[2].abs
      return :wall if nz < 0.02
      return :roof if nz >= Math.cos(75 * Math::PI / 180) && (flat || nz <= Math.cos(1 * Math::PI / 180))
      nil
    end

    # Hệ 2D trên tường: u ngang theo tường, v = Z.
    def self.wall(loops, check = true)
      n = normal(loops[0])
      return nil unless n && kind(n) == :wall
      h = cross([0.0, 0.0, 1.0], n)
      h = mul(h, 1.0 / len(h))
      uv = loops.map { |l| l.map { |p| [dot(p, h), p[2]] } }
      us = uv[0].map { |p| p[0] }
      vs = uv[0].map { |p| p[1] }
      return nil if check && (us.max - us.min < min_wall_w * MM || vs.max - vs.min < min_wall_h * MM)
      { n: n, h: h, o: loops[0][0], uv: uv, box: box(loops[0]) }
    end

    def self.box(pts)
      [(0..2).map { |i| pts.map { |p| p[i] }.min }, (0..2).map { |i| pts.map { |p| p[i] }.max }]
    end

    def self.near_box?(a, b, pad)
      (0..2).all? { |i| a[0][i] <= b[1][i] + pad && b[0][i] <= a[1][i] + pad }
    end

    def self.seg_dist(p, a, b)
      dx = b[0] - a[0]
      dy = b[1] - a[1]
      l2 = dx * dx + dy * dy
      t = l2 < 1e-12 ? 0.0 : [[((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2, 0.0].max, 1.0].min
      Math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dy * t)
    end

    # Trong mặt (tính cả lỗ cửa) hoặc nằm trên viền (sai số 1 mm).
    def self.inside?(p, loops)
      edges = loops.flat_map { |l| l.each_with_index.map { |a, i| [a, l[(i + 1) % l.size]] } }
      return true if edges.any? { |a, b| seg_dist(p, a, b) <= 1.0 * MM }
      edges.count { |a, b| (a[1] > p[1]) != (b[1] > p[1]) && p[0] < a[0] + (b[0] - a[0]) * (p[1] - a[1]) / (b[1] - a[1]) }.odd?
    end

    # Cắt đoạn 2D theo viền tường, giữ các khúc nằm trong. Trả [[t0, t1], ...]
    def self.clip(p, q, loops)
      d = [q[0] - p[0], q[1] - p[1]]
      ts = [0.0, 1.0]
      loops.each do |l|
        l.each_with_index do |a, i|
          b = l[(i + 1) % l.size]
          e = [b[0] - a[0], b[1] - a[1]]
          den = d[0] * e[1] - d[1] * e[0]
          if den.abs > 1e-9
            t = ((a[0] - p[0]) * e[1] - (a[1] - p[1]) * e[0]) / den
            s = ((a[0] - p[0]) * d[1] - (a[1] - p[1]) * d[0]) / den
            ts << t if t > 0 && t < 1 && s >= -1e-9 && s <= 1 + 1e-9
          else
            l2 = d[0] * d[0] + d[1] * d[1]
            [a, b].each do |v|
              t = ((v[0] - p[0]) * d[0] + (v[1] - p[1]) * d[1]) / l2
              ts << t if t > 0 && t < 1
            end
          end
        end
      end
      keep = []
      ts.sort.uniq.each_cons(2) do |t0, t1|
        m = (t0 + t1) / 2.0
        next unless inside?([p[0] + d[0] * m, p[1] + d[1] * m], loops)
        if keep.any? && (keep.last[1] - t0).abs < 1e-9
          keep.last[1] = t1
        else
          keep << [t0, t1]
        end
      end
      keep
    end

    # Đoạn dấu của một mái (các vòng điểm) trên một tường. tol = khe hở tối đa coi là chạm (inch).
    # Trả [[a, b, khe_hở, phía(+1/-1 theo pháp tuyến tường)], ...], a/b nằm trên mặt tường.
    def self.marks(roof_loops, wall, tol)
      n = wall[:n]
      dist = ->(p) { dot(sub(p, wall[:o]), n) }
      pts = roof_loops.flatten(1)
      mean = pts.inject(0.0) { |s, p| s + dist.call(p) } / pts.size
      side = mean < 0 ? -1 : 1
      cand = []
      cross_pts = []
      roof_loops.each do |l|
        l.each_with_index do |a, i|
          b = l[(i + 1) % l.size]
          da = dist.call(a)
          db = dist.call(b)
          # (1) cạnh mái nằm sát mặt tường (chạm, hở hoặc lấn trong khoảng tol)
          cand << [a, b, [da.abs, db.abs].max] if da.abs <= tol && db.abs <= tol
          # (2) mái đâm xuyên mặt tường
          cross_pts << add(a, mul(sub(b, a), da / (da - db))) if (da > 0) != (db > 0)
        end
      end
      lo, hi = pts.map { |p| dist.call(p) }.minmax
      if lo < -tol || hi > tol
        dir = cross(normal(roof_loops[0]), n)
        cross_pts.sort_by { |p| dot(p, dir) }.each_slice(2) { |a, b| cand << [a, b, 0.0] if b }
      end
      out = []
      cand.each do |a, b, gap|
        a2 = sub(a, mul(n, dist.call(a)))
        b2 = sub(b, mul(n, dist.call(b)))
        p = [dot(a2, wall[:h]), a2[2]]
        q = [dot(b2, wall[:h]), b2[2]]
        next if Math.hypot(q[0] - p[0], q[1] - p[1]) < min_len * MM
        clip(p, q, wall[:uv]).each do |t0, t1|
          s = add(a2, mul(sub(b2, a2), t0))
          e = add(a2, mul(sub(b2, a2), t1))
          next if len(sub(e, s)) < min_len * MM
          s, e = e, s if dot(s, wall[:h]) * side > dot(e, wall[:h]) * side # trái -> phải khi nhìn từ phía mái
          next if out.any? { |o| len(sub(o[0], s)) < 2 * MM && len(sub(o[1], e)) < 2 * MM }
          out << [s, e, gap, side]
        end
      end
      out
    end

    # Chiếu ngang (vuông góc mặt tường) các cạnh mái QUAY VỀ tường lên mặt tường, không cần chạm.
    # side: phía mặt tường người dùng đang nhìn (+1/-1 theo pháp tuyến). Trả cùng dạng với marks.
    def self.project(roofs, walls, side)
      return [] if walls.empty?
      n = walls[0][:n]
      o = walls[0][:o]
      toward = mul(n, -side.to_f)
      floor = walls.map { |w| w[:box][0][2] }.min
      segs = []
      roofs.each do |loops|
        pts = loops[0]
        dist = pts.map { |p| dot(sub(p, o), n) * side }
        next if dist.sum / dist.size < 0 # mái ở phía bên kia tường
        next if pts.map { |p| p[2] }.max < floor + 500 * MM # mặt dốc sát sàn (ram), không phải mái
        rn = normal(pts)
        pts.each_with_index do |a, i|
          b = pts[(i + 1) % pts.size]
          d = sub(b, a)
          out = cross(d, rn)
          next if len(out) < 1e-9 || dot(out, toward) / len(out) < 0.3
          a2 = sub(a, mul(n, dot(sub(a, o), n)))
          b2 = sub(b, mul(n, dot(sub(b, o), n)))
          gap = [(dist[i] + dist[(i + 1) % pts.size]) / 2.0, 0.0].max
          walls.each do |w|
            p = [dot(a2, w[:h]), a2[2]]
            q = [dot(b2, w[:h]), b2[2]]
            next if Math.hypot(q[0] - p[0], q[1] - p[1]) < min_len * MM
            clip(p, q, w[:uv]).each do |t0, t1|
              s = add(a2, mul(sub(b2, a2), t0))
              e = add(a2, mul(sub(b2, a2), t1))
              next if len(sub(e, s)) < min_len * MM
              s, e = e, s if dot(s, w[:h]) * side > dot(e, w[:h]) * side
              segs << [s, e, gap, side]
            end
          end
        end
      end
      return [] if segs.empty?
      near = segs.map { |m| m[2] }.min + 1000 * MM # chỉ lấy lớp mái gần tường nhất
      res = []
      segs.select { |m| m[2] <= near }.sort_by { |m| m[2] }.each do |m|
        res << m unless res.any? { |r| len(sub(r[0], m[0])) < 2 * MM && len(sub(r[1], m[1])) < 2 * MM }
      end
      res
    end

    # Cao độ so với gốc trục của mô hình, đơn vị mét: +2.450
    def self.level(z)
      v = (z * 25.4).round
      return '±0.000' if v == 0
      format('%+.3f', v / 1000.0)
    end

    # ---------- SketchUp ----------
    def self.collect(ents, tr, faces)
      ents.each do |e|
        next if e.hidden? || (e.respond_to?(:layer) && e.layer && !e.layer.visible?)
        case e
        when Sketchup::Face
          loops = [e.outer_loop] + e.loops.reject { |l| l == e.outer_loop }
          faces << loops.map { |l| l.vertices.map { |v| p = v.position.transform(tr); [p.x.to_f, p.y.to_f, p.z.to_f] } }
        when Sketchup::Group, Sketchup::ComponentInstance
          next if e.get_attribute(DICT, 'dau')
          collect(e.definition.entities, tr * e.transformation, faces)
        end
      end
      faces
    end

    def self.find(faces, tol, flat = false)
      walls = []
      roofs = []
      faces.each do |loops|
        n = normal(loops[0])
        next unless n
        case kind(n, flat)
        when :wall
          w = wall(loops)
          walls << w if w
        when :roof
          roofs << [loops, box(loops[0])] if area(loops[0]) >= min_roof_m2 * (1000 * MM)**2
        end
      end
      res = []
      walls.each do |w|
        roofs.each do |loops, bx|
          next unless near_box?(bx, w[:box], tol)
          marks(loops, w, tol).each do |m|
            res << [m, w] unless res.any? { |o, _| len(sub(o[0], m[0])) < 2 * MM && len(sub(o[1], m[1])) < 2 * MM }
          end
        end
      end
      [res, walls.size, roofs.size]
    end

    def self.pt(a); Geom::Point3d.new(a[0], a[1], a[2]); end

    def self.label(ents, text, at, x, out, right, mat)
      g = ents.add_group
      g.entities.add_3d_text(text, TextAlignLeft, 'Arial', false, false, 80 * MM, 0.0, 0.0, true, 0.0)
      w = g.bounds.width
      o = right ? add(at, mul(x, -w)) : at
      o = add(o, [0.0, 0.0, 25 * MM])
      g.transformation = Geom::Transformation.axes(pt(o), Geom::Vector3d.new(*x), Geom::Vector3d.new(0, 0, 1), Geom::Vector3d.new(*out))
      g.material = mat
    end

    # key: chỉ thay dấu cũ của đúng mặt tường này (nil = thay tất cả).
    def self.draw(model, res, key = nil)
      ents = model.entities
      old = ents.grep(Sketchup::Group).select { |g| g.get_attribute(DICT, 'dau') && (!key || g.get_attribute(DICT, 'tuong') == key) }
      ents.erase_entities(old) unless old.empty?
      return if res.empty?
      mat = model.materials['Phuc dau mai'] || model.materials.add('Phuc dau mai')
      mat.color = Sketchup::Color.new(220, 30, 30)
      top = ents.add_group
      top.name = 'Dấu mái trên tường'
      top.set_attribute(DICT, 'dau', true)
      top.set_attribute(DICT, 'tuong', key) if key
      top.layer = model.layers['Dau mai'] || model.layers.add('Dau mai')
      done = []
      res.each do |(a, b, _gap, side), w|
        out = mul(w[:n], side)
        lift = mul(out, 1.0 * MM) # nhô 1 mm khỏi mặt tường cho khỏi chìm nét
        p = add(a, lift)
        q = add(b, lift)
        g = top.entities.add_group
        # dải đỏ 15 mm nằm DƯỚI đường dấu: mép trên của dải là đúng vị trí mái
        down = [0.0, 0.0, -15 * MM]
        f = g.entities.add_face(pt(p), pt(q), pt(add(q, down)), pt(add(p, down)))
        if f
          f.material = mat
          f.back_material = mat
        end
        g.entities.add_line(pt(p), pt(q))
        x = cross([0.0, 0.0, 1.0], out)
        [[p, a[2], false], [q, b[2], true]].each do |at, z, right|
          next if done.any? { |d| len(sub(d, at)) < 30 * MM }
          done << at
          label(top.entities, level(z), at, x, out, right, mat)
        end
      end
    end

    def self.report(res, nw, nr, tol_mm)
      if res.empty?
        return "Chưa thấy chỗ mái chạm tường.\nĐã xét #{nw} mặt tường đứng và #{nr} mặt mái dốc (hơn #{min_roof_m2.to_i} m²), khe hở cho phép #{tol_mm.round} mm.\nNếu mái còn hở xa tường, chạy lại và tăng số khe hở."
      end
      lines = res.first(20).each_with_index.map do |((a, b, gap, _), _), i|
        l = (len(sub(b, a)) * 25.4).round
        g = (gap * 25.4).round
        "#{i + 1}. #{level(a[2])} → #{level(b[2])}, dài #{l} mm#{g > 1 ? ", mái hở/lấn #{g} mm" : ''}"
      end
      more = res.size > 20 ? "\n… và #{res.size - 20} đoạn nữa." : ''
      "Đã đánh dấu #{res.size} đoạn lên tường (nhóm \"Dấu mái trên tường\", Ctrl+Z để bỏ).\nCao độ tính bằng mét so với gốc trục:\n#{lines.join("\n")}#{more}"
    end

    # Vẽ trong một bước undo. Trả true nếu xong.
    def self.commit(model, res, key = nil)
      open = false
      model.start_operation('Đánh dấu mái lên tường', true)
      open = true
      draw(model, res, key)
      model.commit_operation
      true
    rescue StandardError => e
      model.abort_operation if open
      UI.messagebox("Lỗi khi đánh dấu: #{e.message}")
      false
    end

    # Cách cũ: tự tìm mọi chỗ mái chạm tường trong cả mô hình.
    def self.auto(model)
      last = Sketchup.read_default('PhucDauMai', 'tol', 30.0).to_f
      ans = UI.inputbox(['Khe hở tối đa vẫn coi là chạm (mm)', 'Tính cả mái bằng (1 = có, 0 = không)'], [last, 0], 'Tự tìm chỗ mái chạm tường')
      return unless ans
      tol_mm = [ans[0].to_f.abs, 1.0].max
      Sketchup.write_default('PhucDauMai', 'tol', tol_mm)
      res, nw, nr = find(collect(model.entities, Geom::Transformation.new, []), tol_mm * MM, ans[1].to_i == 1)
      UI.messagebox(report(res, nw, nr, tol_mm), MB_OK) if commit(model, res)
    end

    # Chiếu mái lên mặt tường vừa bấm (face, tr = vị trí của nhóm chứa nó, eye = mắt nhìn).
    def self.on_wall(model, face, tr, eye)
      world = lambda do |f|
        loops = [f.outer_loop] + f.loops.reject { |l| l == f.outer_loop }
        loops.map { |l| l.vertices.map { |v| p = v.position.transform(tr); [p.x.to_f, p.y.to_f, p.z.to_f] } }
      end
      clicked = wall(world.call(face), false)
      return UI.messagebox('Chỗ bấm không phải mặt tường đứng. Bấm vào mặt tường cần chiếu mái sang.') unless clicked
      # gộp các mảnh cùng mặt phẳng trong cùng nhóm (tường bị đường nét chia đôi)
      walls = [clicked]
      face.parent.entities.grep(Sketchup::Face).each do |f|
        next if f == face || f.hidden?
        w = wall(world.call(f), false)
        walls << w if w && dot(w[:n], clicked[:n]).abs > 0.9999 && dot(sub(w[:o], clicked[:o]), clicked[:n]).abs < 1 * MM
      end
      side = dot(sub(eye, clicked[:o]), clicked[:n]) < 0 ? -1 : 1
      roofs = collect(model.entities, Geom::Transformation.new, []).select do |loops|
        n = normal(loops[0])
        n && kind(n) == :roof && area(loops[0]) >= min_roof_m2 * (1000 * MM)**2
      end
      marks = project(roofs, walls, side)
      if marks.empty?
        return UI.messagebox("Không chiếu được nét nào lên mặt này.\nĐã xét #{roofs.size} mặt mái dốc. Mái phải nằm phía bạn đang nhìn mặt tường và thấp hơn đầu tường.")
      end
      key = (clicked[:n].map { |v| (v.abs * 100).round } + [(dot(clicked[:o], clicked[:n]).abs * 25.4).round, side]).join(',')
      res = marks.map { |m| [m, clicked] }
      return unless commit(model, res, key)
      lines = marks.first(20).each_with_index.map do |(a, b, gap, _), i|
        g = (gap * 25.4).round
        "#{i + 1}. #{level(a[2])} → #{level(b[2])}, dài #{(len(sub(b, a)) * 25.4).round} mm#{g > 1 ? ", mái cách tường #{g} mm" : ''}"
      end
      UI.messagebox("Đã chiếu #{marks.size} đoạn lên mặt tường vừa bấm (Ctrl+Z để bỏ).\nCao độ tính bằng mét so với gốc trục:\n#{lines.join("\n")}", MB_OK)
    end

    class Picker
      def activate
        model = Sketchup.active_model
        nil while model.active_path && model.close_active
        status
      end

      def status
        Sketchup.status_text = 'Bấm vào MẶT TƯỜNG cần chiếu mái sang (Enter: tự tìm chỗ mái chạm tường, Esc: thoát)'
      end

      def resume(_view)
        status
      end

      def onCancel(_reason, _view)
        Sketchup.active_model.select_tool(nil)
      end

      def onReturn(_view)
        DauMaiTuong.auto(Sketchup.active_model)
      end

      def onLButtonDown(_flags, x, y, view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        face = ph.picked_face
        i = face && (0...ph.count).find { |k| ph.leaf_at(k) == face }
        unless i
          UI.messagebox('Chỗ đó không phải mặt. Bấm vào mặt tường cần chiếu mái sang.')
          return
        end
        e = view.camera.eye
        DauMaiTuong.on_wall(view.model, face, ph.transformation_at(i), [e.x.to_f, e.y.to_f, e.z.to_f])
        status
      rescue StandardError => e
        UI.messagebox("Không chiếu được: #{e.message}")
      end
    end

    def self.show
      Sketchup.active_model.select_tool(Picker.new)
    end
  end
end
