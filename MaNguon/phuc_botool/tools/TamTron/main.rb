# encoding: UTF-8
# @name: Tâm đường tròn
# @group: Mô hình
# @desc: Chọn đường tròn, cung hoặc mặt tròn rồi bấm: đặt điểm dẫn và dấu + đúng tâm, hiện đường kính. Đường tròn đã vỡ thành đoạn thẳng vẫn tìm được.
# @version: 1.0.4
# @date: 2026-12-12
# @icon: circle
# @module: PhucBoTool::TamTron

module PhucBoTool
  module TamTron
    SAI_SO = 0.005 # cho phép lệch 0,5% bán kính

    def self.sub(a, b)
      a.zip(b).map { |x, y| x - y }
    end
    def self.dot(a, b)
      a.zip(b).sum { |x, y| x * y }
    end
    def self.cross(a, b)
      [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
    end

    KHIT = 0.0001 # đỉnh thật của đường tròn khớp gần như tuyệt đối

    # points: các đỉnh [x,y,z]. Trả về [tâm, bán kính, pháp tuyến] hoặc nil nếu không phải đường tròn.
    def self.circle(points, tol = SAI_SO)
      return nil if points.size < 3
      p0 = points[0]
      p1 = points.max_by { |p| dot(sub(p, p0), sub(p, p0)) }
      a = sub(p1, p0)
      p2 = points.max_by { |p| c = cross(a, sub(p, p0)); dot(c, c) }
      b = sub(p2, p0)
      n = cross(a, b)
      n2 = dot(n, n)
      return nil if n2 <= 1e-9 * dot(a, a)**2 # các điểm gần thẳng hàng
      u = cross(b, n)
      v = cross(n, a)
      center = (0..2).map { |i| p0[i] + (dot(a, a) * u[i] + dot(b, b) * v[i]) / (2 * n2) }
      r = Math.sqrt(dot(sub(p0, center), sub(p0, center)))
      unit = n.map { |x| x / Math.sqrt(n2) }
      ok = points.all? do |p|
        d = sub(p, center)
        (Math.sqrt(dot(d, d)) - r).abs <= tol * r && dot(d, unit).abs <= tol * r
      end
      ok ? [center, r, unit] : nil
    end

    # Mặt tròn bị đường thẳng cắt ngang: đỉnh ở chỗ cắt nằm giữa đoạn của đường tròn nên lệch vào trong.
    # Lấy đường tròn có nhiều đỉnh nằm khít nhất (ít nhất 8 đỉnh và 60% số đỉnh), bỏ qua đỉnh lệch.
    def self.circle_most(points)
      return nil if points.size < 8
      best = consensus(points)
      best.size >= 8 && best.size >= 0.6 * points.size ? circle(best, KHIT) : nil
    end

    # các đỉnh cùng nằm trên một đường tròn, nhiều nhất có thể
    def self.consensus(points)
      return [] if points.size < 3
      rnd = Random.new(1) # cố định để bấm lần nào cũng ra như nhau
      best = []
      300.times do
        c = circle(points.sample(3, random: rnd))
        next unless c
        center, r, unit = c
        on = points.select do |p|
          d = sub(p, center)
          (Math.sqrt(dot(d, d)) - r).abs <= KHIT * r && dot(d, unit).abs <= KHIT * r
        end
        best = on if on.size > best.size
      end
      best
    end

    # Vành tròn (mặt trên tường tròn): hai vòng đồng tâm nối với nhau. Trả về vòng nhiều đỉnh hơn.
    def self.ring(points)
      first = consensus(points)
      second = consensus(points - first)
      return nil if second.size < 8 || first.size + second.size < 0.6 * points.size
      a = circle(first, KHIT)
      b = circle(second, KHIT)
      return nil unless a && b
      d = sub(a[0], b[0])
      Math.sqrt(dot(d, d)) <= 0.001 * a[1] ? a : nil
    end

    def self.fit(points)
      circle(points, KHIT) || circle_most(points) || ring(points) || circle(points)
    end

    # Viền ngoài cùng của cả phần chọn (bao lồi): bên trong có bao nhiêu nét cũng không ảnh hưởng.
    # Chỉ nhận khi đường tròn ôm trọn mọi điểm, nên chọn nhiều đường tròn rời vẫn ra từng tâm.
    def self.outer(points)
      return nil if points.size < 8
      p0 = points[0]
      a = sub(points.max_by { |p| d = sub(p, p0); dot(d, d) }, p0)
      b = sub(points.max_by { |p| c = cross(a, sub(p, p0)); dot(c, c) }, p0)
      n = cross(a, b)
      size = Math.sqrt(dot(a, a))
      return nil if Math.sqrt(dot(n, n)) <= 1e-6 * size * size
      n = n.map { |x| x / Math.sqrt(dot(n, n)) }
      return nil unless points.all? { |p| dot(sub(p, p0), n).abs <= SAI_SO * size } # không cùng mặt phẳng
      u = a.map { |x| x / size }
      v = cross(n, u)
      flat = points.map { |p| d = sub(p, p0); [dot(d, u), dot(d, v), p] }.sort_by { |q| [q[0], q[1]] }
      turn = ->(o, q, r) { (q[0] - o[0]) * (r[1] - o[1]) - (q[1] - o[1]) * (r[0] - o[0]) }
      half = lambda do |list|
        list.each_with_object([]) do |q, h|
          h.pop while h.size >= 2 && turn.call(h[-2], h[-1], q) <= 1e-9 * size * size
          h << q
        end[0...-1]
      end
      hull = (half.call(flat) + half.call(flat.reverse)).map { |q| q[2] }
      return nil if hull.size < 8
      c = fit(hull)
      return nil unless c && points.all? { |p| d = sub(p, c[0]); Math.sqrt(dot(d, d)) <= c[1] * (1 + SAI_SO) }
      c
    end

    # Gom cạnh: cạnh cùng một đường cong đi chung; cạnh rời thì gom theo chỗ nối đỉnh.
    def self.chains(edges)
      curved, loose = edges.partition(&:curve)
      groups = curved.group_by(&:curve).values
      left = loose.to_h { |e| [e, true] }
      until left.empty?
        stack = [left.keys.first]
        left.delete(stack[0])
        chain = []
        while (e = stack.pop)
          chain << e
          e.vertices.each { |vt| vt.edges.each { |f| stack << f if left.delete(f) } }
        end
        groups << chain
      end
      groups
    end

    def self.show
      model = Sketchup.active_model
      sel = model.selection.to_a
      edges = (sel.grep(Sketchup::Edge) + sel.grep(Sketchup::Face).flat_map { |f| f.loops.flat_map(&:edges) }).uniq
      if edges.empty?
        UI.messagebox('Chọn đường tròn, cung tròn hoặc mặt tròn trước (trong group thì double-click vào).')
        return
      end
      found = []
      bad = 0
      whole = outer(edges.flat_map(&:vertices).uniq.map { |vt| vt.position.to_a.map(&:to_f) })
      found << whole if whole
      (whole ? [] : chains(edges)).each do |chain|
        c = fit(chain.flat_map(&:vertices).uniq.map { |vt| vt.position.to_a.map(&:to_f) })
        next bad += 1 unless c
        found << c unless found.any? { |o| Math.sqrt(dot(sub(o[0], c[0]), sub(o[0], c[0]))) < 0.05 }
      end
      if found.empty?
        UI.messagebox("Không tìm được đường tròn trong phần đang chọn (#{edges.size} cạnh). Thử chọn riêng một cung tròn.")
        return
      end
      model.start_operation('Tâm đường tròn', true)
      found.each do |center, r, n|
        ents = model.active_entities
        ents.add_cpoint(center)
        x = cross(n, n[2].abs < 0.9 ? [0, 0, 1] : [1, 0, 0])
        x = x.map { |k| k / Math.sqrt(dot(x, x)) }
        [x, cross(n, x)].each do |d|
          ents.add_cline((0..2).map { |i| center[i] - d[i] * r * 0.15 }, (0..2).map { |i| center[i] + d[i] * r * 0.15 })
        end
      end
      model.commit_operation
      info = found.map { |_, r, _| "Ø #{(r * 2 * 25.4).round(1)} mm" }.uniq.join(', ')
      msg = "Đã đặt #{found.size} tâm (#{info})#{bad.zero? ? '' : ", bỏ qua #{bad} đường không tròn"}."
      Sketchup.status_text = msg
      puts msg
    end
  end
end
