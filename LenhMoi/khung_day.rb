# encoding: UTF-8
# Đổi các khung chống trong block đã chọn sang KIỂU KHUNG DÀY theo ảnh ref (gỗ to, chân xiên đơn, giằng ngang nhiều tầng,
# thanh sàn), mọi khung CÙNG kiểu, cùng độ dày, cùng khoảng cách. Dựng ra BẢN CHÉP kế bên, block gốc không đổi.
# Bao cát giữ nguyên chỗ cũ (chân khung vẫn vươn ra đúng chỗ bao). Mỗi lần chạy tự xoá bản chép do chính script này tạo lần trước.
# Cách dùng: chọn CẢ block đỏ (một group/component) rồi chạy. shortcut: chưa vẽ bu lông; bao cát không dời theo khung mới.
# Số đo kiểu dày là SUY LUẬN từ ảnh ref (chân xiên rộng bằng thanh đứng, dày 1,4 lần), sửa trong hộp số.
module PhucKhungDay
  TAG = 'PhucKhungDay'.freeze

  # chọn đều khoảng cách: ts = vị trí dọc tường đã sắp tăng dần; trả về chỉ số được giữ
  def self.chon_deu(ts)
    return (0...ts.size).to_a if ts.size < 3
    gaps = ts.each_cons(2).map { |a, b| b - a }.sort
    m = gaps[gaps.size / 2]
    keep = [0]
    loop do
      want = ts[keep.last] + m
      cand = (keep.last + 1...ts.size).min_by { |i| (ts[i] - want).abs }
      break unless cand && (ts[cand] - want).abs <= m * 0.5
      keep << cand
    end
    keep << ts.size - 1 if ts[-1] - ts[keep.last] > m * 0.5
    keep
  end

  def self.tu_kiem
    ts = [0, 1000, 2100, 3000, 4200, 5000]
    k = chon_deu(ts)
    raise 'chon_deu sai' unless k.first == 0 && k.last == 5 && k.size >= 5
    raise 'chon_deu 2 khung' unless chon_deu([0, 500]) == [0, 1]
    true
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.up
    Geom::Vector3d.new(0, 0, 1)
  end

  def self.old_name?(e)
    e.name.to_s =~ /\A(Cay chong|Chong |Thanh noi chan|Mep de|He chong)/
  end

  def self.target?(e)
    ['He chong chu A', 'He chong day', 'He chong chuan'].include?(e.name.to_s)
  end

  def self.has_target?(e)
    group?(e) && (target?(e) || e.definition.entities.any? { |c| has_target?(c) })
  end

  def self.material(model, name, rgb)
    model.materials[name] || model.materials.add(name).tap { |m| m.color = Sketchup::Color.new(*rgb) }
  end

  # thanh tiết diện chữ nhật lat × inp (lat = ngang tường, inp = trong mặt phẳng thanh), đầu cắt phẳng theo (điểm, pháp tuyến)
  def self.bar(ents, a, b, lat, inp, cut_a, cut_b, mat)
    v = b - a
    return if v.length < lat
    v.normalize!
    side = v.cross(up)
    side = Geom::Vector3d.new(1, 0, 0) if side.length < 0.001
    side.normalize!
    top = side.cross(v).normalize
    ring = lambda do |p, cut|
      [[-1, -1], [1, -1], [1, 1], [-1, 1]].map do |x, y|
        q = Geom::Point3d.new(p.x + (side.x * x * lat + top.x * y * inp) / 2,
                              p.y + (side.y * x * lat + top.y * y * inp) / 2,
                              p.z + (side.z * x * lat + top.z * y * inp) / 2)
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

  # khối hộp gỗ (vật liệu 'Go khung', 8 đỉnh) -> [loại, đỉnh]
  def self.wood_box(e, tr)
    return unless e.material && e.material.name == 'Go khung'
    pts = e.definition.entities.grep(Sketchup::Face).flat_map(&:vertices).uniq.map { |v| v.position.transform(tr) }
    return unless pts.size == 8
    dz = pts.map(&:z).max - pts.map(&:z).min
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

  # thanh đứng -> vị trí, hướng chống ra phía ngoài (theo thanh ngang gần nhất), bề rộng
  def self.pick_of(stud, rails)
    cx, cy, = center(stud)
    floor = stud.map(&:z).min
    tall = stud.map(&:z).max - floor
    best = nil
    rails.each do |r|
      rx, ry, rz = center(r)
      next if rz < floor + tall * 0.7 || rz > floor + tall * 1.3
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

  def self.pt(p, out, z, side = 0)
    n = p[:n]
    Geom::Point3d.new(p[:x] + n.x * out - n.y * side, p[:y] + n.y * out + n.x * side, p[:floor] + z)
  end

  # KHUNG DÀY theo ref (đo lại 19.12): o = [đỉnh chân xiên %, chân vươn ra %, tầng giằng thấp %, tầng giằng cao %, hệ số dày]
  # Mặc định 96 / 35 / 17 / 65: chân xiên dốc (vươn ~35% chiều cao), 3 thanh chống ngắn đặt GIỮA bề rộng chân ở 17, 41, 65% chiều cao,
  # hai thanh chéo phụ (hình chữ K) hạ về chân thanh đứng, thanh sàn. Số đo lấy từ ảnh (SUY LUẬN, tỷ lệ theo chiều cao tấm).
  def self.frame(ents, p, o, mat)
    h = p[:tall]
    w = p[:width]
    k = o[4]
    top, reach, low, high = o[0, 4].map { |v| h * v / 100.0 }
    mid = (low + high) / 2
    n = p[:n]
    leg = ->(z) { reach * (1 - z / top) }
    s = w * k
    c = w * 0.7 * k
    # chân xiên đơn, rộng bằng thanh đứng, đỉnh sát đỉnh thanh đứng
    a = pt(p, 0, top)
    b = pt(p, reach, 0)
    bar(ents, a, b, s * 0.9, s * 1.2, [a, n], [b, up], mat)
    # hai thanh chéo phụ hình chữ K: thanh đứng thấp -> chân xiên tầng giữa; thanh đứng tầng cao -> chân xiên tầng giữa
    [[low * 0.6, mid], [high, mid]].each do |zs, zl|
      a = pt(p, 0, zs)
      b = pt(p, leg.call(zl), zl)
      bar(ents, a, b, c, c, [a, n], [b, n], mat)
    end
    # thanh sàn dưới chân xiên và thanh chéo đáy
    a = pt(p, -w, s / 2)
    b = pt(p, reach + w * 1.6, s / 2)
    bar(ents, a, b, s, s, [a, n], [b, n], mat)
    a = pt(p, 0, s)
    b = pt(p, leg.call(low), low)
    bar(ents, a, b, c, c, [a, n], [b, n], mat)
    # 3 thanh chống NGẮN, một thanh ở giữa bề rộng chân (không kẹp hai bên), nối thanh đứng với chân xiên
    [low, mid, high].each do |zz|
      a = pt(p, 0, zz)
      b = pt(p, leg.call(zz) + s * 0.4, zz)
      bar(ents, a, b, c, c, [a, n], [b, n], mat)
    end
  end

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
        next unless d > 0 && d < a[:tall] * 1.4
        next if (dx * a[:n].x + dy * a[:n].y).abs > a[:width] * 3 || (b[:floor] - a[:floor]).abs > a[:width]
        [d, b]
      end.compact.min_by(&:first)
      out << [a, near[1]] if near
    end
    out
  end

  # thanh nối dọc song song tường nối các khung kề nhau: 2 thanh mảnh sát mặt thanh đứng (tầng cao và tầng giữa) + 1 thanh sàn trước chân
  def self.rails(ents, a, b, o, mat)
    w = a[:width]
    s = w * 0.6 * o[4]
    top, reach, low, high = o[0, 4].map { |v| a[:tall] * v / 100.0 }
    mid = (low + high) / 2
    [[w * 0.9, high], [w * 0.9, mid], [reach + w, s * 1.5]].each do |out, z|
      p = pt(a, out, z)
      q = pt(b, out, z)
      v = (q - p).normalize
      from = Geom::Point3d.new(p.x - v.x * w, p.y - v.y * w, p.z)
      to = Geom::Point3d.new(q.x + v.x * w, q.y + v.y * w, q.z)
      bar(ents, from, to, s, s, [from, v], [to, v], mat)
    end
  end

  # nhóm các khung cùng một dãy tường, sắp theo vị trí dọc tường
  def self.runs(picks)
    list = []
    picks.each do |p|
      run = list.find do |r|
        q = r[0]
        q[:n].x * p[:n].x + q[:n].y * p[:n].y > 0.98 &&
          ((p[:x] - q[:x]) * q[:n].x + (p[:y] - q[:y]) * q[:n].y).abs < q[:width] * 3
      end
      run ? run << p : list << [p]
    end
    list.each { |r| r.sort_by! { |p| p[:x] * -p[:n].y + p[:y] * p[:n].x } }
  end

  # đi xuống các nhóm chứa hệ chống, tách riêng (make_unique) từng nấc rồi ẩn thanh cũ; bao cát giữ lại
  def self.hide_old(e, tr, frames)
    e.make_unique
    world = tr * e.transformation
    if ['He chong day', 'He chong chuan'].include?(e.name.to_s)
      e.hidden = true
    elsif target?(e)
      e.definition.entities.to_a.each do |c|
        next unless group?(c)
        is_frame = c.name.to_s =~ /\AChong \d+\z/
        next unless is_frame || wood_box(c, c.transformation)
        frames << [c.bounds.center.transform(world), c.hidden?] if is_frame
        c.hidden = true
      end
    else
      e.definition.entities.to_a.each { |c| hide_old(c, world, frames) if has_target?(c) }
    end
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    # tự tìm trong toàn model (không dùng vùng chọn): mọi nhóm cấp ngoài có hệ chống chữ A
    srcs = model.entities.to_a.select { |e| group?(e) && !e.hidden? && !e.get_attribute(TAG, 'ban') && has_target?(e) }
    return UI.messagebox('Không thấy hệ chống chữ A nào trong model. Không cần chọn gì; chụp Outliner gửi Claude.') if srcs.empty?
    got = UI.inputbox(['Đỉnh chân xiên (% chiều cao)', 'Chân vươn ra (% chiều cao)', 'Giằng thấp (%)', 'Giằng cao (%)',
                       'Độ dày (1 = bằng thanh đứng)', 'Khung đều khoảng cách (1 = có, 0 = không)'],
                      [96.0, 35.0, 17.0, 65.0, 1.0, 1], 'Khung dày theo ref, đồng đều')
    return unless got
    o = got[0, 5].map(&:to_f)
    model.start_operation('Khung dày theo ref', true)
    model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
    srcs.each do |src|
    b = src.bounds
    dx = b.width * 1.15
    60.times do # đặt kế bên, không đè nhóm nào đang hiện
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
    copy.name = "#{src.name.to_s.empty? ? 'Block' : src.name} - khung day"
    frames = []
    copy.definition.entities.to_a.each do |c|
      next unless group?(c)
      hide_old(c, copy.transformation, frames) if has_target?(c)
    end
    found = scan(copy.definition.entities, copy.transformation, { dung: [], ngang: [], xien: [] })
    picks = found[:dung].map { |q| pick_of(q, found[:ngang]) }.compact
    if picks.empty?
      model.abort_operation
      return UI.messagebox("Không tìm được thanh đứng (đứng #{found[:dung].size}, ngang #{found[:ngang].size}).\nChụp thông báo này gửi Claude.")
    end
    n_all = picks.size
    # khung người dùng đã bấm bỏ chống thì không dựng lại
    picks.reject! do |p|
      nr = frames.min_by { |c, _| Math.hypot(c.x - p[:x], c.y - p[:y]) }
      nr && nr[1] && Math.hypot(nr[0].x - p[:x], nr[0].y - p[:y]) < p[:tall] * 0.6
    end
    if got[5].to_i == 1
      picks = runs(picks).flat_map { |r| chon_deu(r.map { |p| p[:x] * -p[:n].y + p[:y] * p[:n].x }).map { |i| r[i] } }
    end
    mat = material(model, 'Go khung', [222, 184, 135])
    g = model.entities.add_group
    picks.each_with_index do |p, i|
      one = g.entities.add_group
      one.name = "Chong #{i + 1}"
      frame(one.entities, p, o, mat)
    end
    pairs(picks).each { |a, c| rails(g.entities, a, c, o, mat) }
    inner = copy.definition.entities.add_instance(g.definition, copy.transformation.inverse * g.transformation)
    inner.name = 'He chong day'
    g.erase!
    end
    model.commit_operation
    model.selection.clear
    model.active_view.zoom([copy])
    UI.messagebox("Đã dựng #{picks.size} khung dày (tìm thấy #{n_all} thanh đứng có chống) ở bản chép kế bên.\nBlock gốc không đổi; bao cát giữ chỗ cũ. Chạy lại sẽ thay bản chép này. Chưa vừa ý thì Ctrl+Z.")
  end
end

if defined?(Sketchup)
  PhucKhungDay.start
else
  puts PhucKhungDay.tu_kiem ? 'tự kiểm OK' : 'tự kiểm LỖI'
end
