# encoding: UTF-8
# Thay các khung chống trong block đã chọn bằng "HỆ KHUNG CHUẨN" của Nho (file hệ khung chuẩn.skp, báo cáo -cho-claude.txt).
# Số đo lấy từ báo cáo đó (m, khung cao 4,19): cột 0,10x0,05 (dùng cột có sẵn của công trình, không dựng lại);
# chân xiên 2,14 x 3,60 (đỉnh 3,66, tiết diện 0,05 x 0,10); 3 thanh ngang kẹp đôi ở z 0,14 / 1,57 / 3,00, dài 2,38 / 1,40 / 0,57,
# mỗi thanh 0,02 x 0,10; thanh chống chéo 0,88 x 1,77 từ sàn (x 0,28) lên chân xiên; 3 khung cách nhau ~1,86;
# 2 thanh dọc 0,05 x 0,15 trên 2 thanh ngang cao + xà sàn 0,15 x 0,05 trước chân (z 0,19).
# Mọi kích thước TỈ LỆ theo chiều cao cột của công trình (hệ số = cao / 4,19).
# SUY LUẬN: cao độ của 2 thanh dọc (đặt ngay trên thanh ngang giữa và trên) vì báo cáo chỉ ghi z 1,62 cho nhóm 3 thanh.
# Dựng BẢN CHÉP kế bên, block gốc không đổi; bao cát giữ chỗ cũ; mỗi lần chạy tự xoá bản chép do chính script này tạo.
# Cách dùng: chọn NGUYÊN phương án (đế + block đỏ + mọi thứ của phương án) rồi chạy; ra một phương án mới kế bên, cách đủ xa để không đè.
module PhucKhungChuan
  TAG = 'PhucKhungChuan'.freeze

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

  def self.copies
    @copies ||= []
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

  H0 = 4.19 # chiều cao cột của hệ khung chuẩn (m)

  # một khung chuẩn tại cột p; k = hệ số tỉ lệ nhân thêm; kích thước chuẩn tính bằng m rồi nhân f = cao / 4,19
  def self.frame(ents, p, k, mat)
    n = p[:n]
    f = p[:tall] / H0 * k
    q = ->(out, z, side = 0) { pt(p, out * f, z * f, side * f) }
    a = q.call(0.05, 3.62)
    b = q.call(2.10, 0.10)
    bar(ents, a, b, 0.05 * f, 0.10 * f, [a, n], [b, up], mat)
    [[0.14, 2.38], [1.57, 1.40], [3.00, 0.57]].each do |z, len|
      [-1, 1].each do |sg|
        a = q.call(0, z, sg * 0.035)
        b = q.call(len, z, sg * 0.035)
        bar(ents, a, b, 0.02 * f, 0.10 * f, [a, n], [b, n], mat)
      end
    end
    a = q.call(0.33, 0.05)
    b = q.call(1.11, 1.70)
    bar(ents, a, b, 0.05 * f, 0.08 * f, [a, up], [b, n], mat)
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

  # thanh dọc nối các khung: 2 thanh trên thanh ngang giữa và trên (0,05 x 0,15) + xà sàn trước chân (0,15 x 0,05)
  def self.rails(ents, a, b, k, mat)
    f = a[:tall] / H0 * k
    [[0.125, 1.695, 0.05, 0.15], [0.125, 3.125, 0.05, 0.15], [2.245, 0.215, 0.15, 0.05]].each do |out, z, lat, inp|
      p = pt(a, out * f, z * f)
      q = pt(b, out * f, z * f)
      v = (q - p).normalize
      from = Geom::Point3d.new(p.x - v.x * 0.1 * f, p.y - v.y * 0.1 * f, p.z)
      to = Geom::Point3d.new(q.x + v.x * 0.1 * f, q.y + v.y * 0.1 * f, q.z)
      bar(ents, from, to, lat * f, inp * f, [from, v], [to, v], mat)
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

  # chép một vật vào nhóm: group/component giữ nguyên transformation, nét và mặt chép theo toạ độ
  def self.copy_one(ents, e)
    case e
    when Sketchup::Group, Sketchup::ComponentInstance
      c = ents.add_instance(e.definition, e.transformation)
      c.name = e.name
      c.material = e.material
      c.layer = e.layer
      c.hidden = e.hidden?
    when Sketchup::Edge
      ents.add_line(e.start.position, e.end.position)
    when Sketchup::Face
      f = ents.add_face(e.outer_loop.vertices.map(&:position))
      f.material = e.material if f
    end
  end

  # tự tìm phương án trong toàn model (KHÔNG dùng vùng chọn): nhóm cấp ngoài có hệ chống chữ A
  # + mọi nhóm cấp ngoài kề đó (đế, block...) trùng vùng mặt bằng; nhóm quá lớn (bối cảnh) bị bỏ
  def self.tim_pa(model)
    tops = model.entities.to_a.select { |e| group?(e) && !e.hidden? && !e.get_attribute(TAG, 'ban') }
    tg = tops.select { |e| has_target?(e) }
    cl = []
    tg.each do |e|
      c = cl.find { |x| x[:b].min.x < e.bounds.max.x && x[:b].max.x > e.bounds.min.x && x[:b].min.y < e.bounds.max.y && x[:b].max.y > e.bounds.min.y }
      if c
        c[:t] << e
        c[:b].add(e.bounds)
      else
        bb = Geom::BoundingBox.new
        bb.add(e.bounds)
        cl << { t: [e], b: bb }
      end
    end
    cl.map do |c|
      w = c[:b].width
      c[:t] | tops.select do |e|
        eb = e.bounds
        eb.width < w * 3 && eb.height < c[:b].height * 3 &&
          eb.max.x > c[:b].min.x && eb.min.x < c[:b].max.x && eb.max.y > c[:b].min.y && eb.min.y < c[:b].max.y
      end
    end
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    cl = tim_pa(model)
    return UI.messagebox('Không thấy hệ chống chữ A nào trong model (nhóm cấp ngoài, đang hiện). Không cần chọn gì; chụp màn hình Outliner gửi Claude.') if cl.empty?
    got = UI.inputbox(['Hệ số tỉ lệ khung (1 = đúng tỉ lệ chuẩn)', 'Khung đều khoảng cách (1 = có, 0 = không)'],
                      [1.0, 1], 'Hệ khung chuẩn của Nho')
    return unless got
    o = got[0].to_f
    o = 1.0 if o <= 0
    model.start_operation('Khung chuẩn', true)
    model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
    kq = []
    cl.each do |sel|
      r = build(model, sel, o, got[1].to_i)
      if r.nil?
        model.abort_operation
        return
      end
      kq << r
    end
    model.commit_operation
    model.selection.clear
    UI.messagebox("Đã tạo #{kq.size} phương án khung chuẩn mới kế bên (tự tìm, không cần chọn): #{kq.join('; ')}.\nPhương án gốc không đổi. Chạy lại sẽ thay các bản này. Chưa vừa ý thì Ctrl+Z.")
  end

  def self.build(model, sel, o, deu)
    box = Geom::BoundingBox.new
    sel.each { |e| box.add(e.bounds) }
    # chép NGUYÊN phương án (đế + block + mọi thứ chọn) vào một nhóm mới, đặt kế bên theo hàng, không đè vật khác
    copy = model.entities.add_group
    sel.each { |e| copy_one(copy.entities, e) }
    others = model.entities.to_a.select { |e| group?(e) && !e.hidden? && !e.equal?(copy) && !sel.include?(e) }
    step = box.width * 1.15
    dx = step
    60.times do
      lo = box.min.x + dx
      hi = box.max.x + dx
      hit = others.any? do |e|
        eb = e.bounds
        eb.max.x > lo && eb.min.x < hi && eb.max.y > box.min.y && eb.min.y < box.max.y
      end
      break unless hit
      dx += step
    end
    copy.transform!(Geom::Transformation.translation([dx, 0, 0]))
    copy.set_attribute(TAG, 'ban', true)
    first = sel.find { |e| group?(e) && !e.name.to_s.empty? }
    copy.name = "#{first ? first.name : 'Phuong an'} - khung chuan"
    copy.make_unique
    frames = []
    copy.definition.entities.to_a.each do |c|
      next unless group?(c)
      hide_old(c, copy.transformation, frames) if has_target?(c)
    end
    found = scan(copy.definition.entities, copy.transformation, { dung: [], ngang: [], xien: [] })
    picks = found[:dung].map { |q| pick_of(q, found[:ngang]) }.compact
    if picks.empty?
      UI.messagebox("Không tìm được thanh đứng (đứng #{found[:dung].size}, ngang #{found[:ngang].size}).\nChụp thông báo này gửi Claude.")
      return nil
    end
    n_all = picks.size
    # khung người dùng đã bấm bỏ chống thì không dựng lại
    picks.reject! do |p|
      nr = frames.min_by { |c, _| Math.hypot(c.x - p[:x], c.y - p[:y]) }
      nr && nr[1] && Math.hypot(nr[0].x - p[:x], nr[0].y - p[:y]) < p[:tall] * 0.6
    end
    if deu == 1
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
    inner.name = 'He chong chuan'
    g.erase!
    model.active_view.zoom([copy])
    copies << copy
    "#{copy.name}: #{picks.size}/#{n_all} khung"
  end
end

if defined?(Sketchup)
  PhucKhungChuan.start
else
  puts PhucKhungChuan.tu_kiem ? 'tự kiểm OK' : 'tự kiểm LỖI'
end
