# encoding: UTF-8
# PHƯƠNG ÁN MỚI: KHUNG CHUẨN + BAO CÁT, MỘT FILE CHẠY ĐỘC LẬP (Nho, 19.12.2026).
# KHÔNG cần chọn gì, KHÔNG cần chạy script nào trước. Thả file vào "Chạy file .rb" (hoặc chạy trong "Chạy lệnh mới của Claude").
# Tự làm trong MỘT lần chạy, MỘT bước Ctrl+Z:
#   1) tìm mọi phương án có hệ chống chữ A trong model (nhóm cấp ngoài đang hiện: đế + block đỏ + khung cũ + bao cát);
#   2) chép mỗi phương án thành bản MỚI kế bên (không đè), thay khung cũ bằng hệ khung chuẩn của Nho (ẩn khung cũ, không xoá);
#   3) ẩn đống bao cát cũ trong bản mới, đặt bao cát lên chân xiên từng khung như ảnh ref.
# Phương án gốc không đổi. Chạy lại sẽ tự xoá các bản do chính file này (và khung_chuan.rb / bao_cat_len_khung.rb) tạo.
# Số đo khung chuẩn, số bao mỗi chân (3-2-1 lặp), cỡ bao: xem phần đầu từng module bên dưới; đều là SUY LUẬN từ ảnh/báo cáo, CHƯA chạy trên SketchUp thật.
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

module PhucBaoCat
  TAG = 'PhucBaoCat'.freeze
  PATTERN = [3, 2, 1].freeze
  # (out, side, level, tilt) theo đơn vị: out = nửa bề rộng bao, side = bề dài bao L, level = số bao dưới
  SPOTS = [[1.0, 0.0, 0, 0.0], [1.0, 0.62, 0, 0.0], [1.05, 0.30, 1, -0.18]].freeze

  def self.spots(n)
    SPOTS.first([[n, 1].max, 3].min)
  end

  def self.tu_kiem
    raise 'spots 3' unless spots(3).size == 3 && spots(1).size == 1 && spots(2).size == 2
    raise 'cycle' unless (0..5).map { |i| PATTERN[i % 3] } == [3, 2, 1, 3, 2, 1]
    true
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.bag?(e)
    return false unless group?(e) && !e.hidden?
    n = e.name.to_s
    return false if n == 'He chong chuan' || n == 'Bao cat len khung'
    n == 'Bao cat that' || n.start_with?('Bao cat') || e.definition.name.to_s.start_with?('Component_35') ||
      (e.material && e.material.name.to_s.start_with?('Bao cat'))
  end

  # có hệ khung chuẩn bên trong (đệ quy vài tầng)
  def self.has_chuan?(e, depth = 5)
    return false if depth < 0 || !group?(e) || e.hidden?
    return true if e.name.to_s == 'He chong chuan'
    e.definition.entities.any? { |c| has_chuan?(c, depth - 1) }
  end

  def self.has_bag?(e, depth = 5)
    return false if depth < 0 || !group?(e) || e.hidden?
    return true if bag?(e)
    return false if e.name.to_s == 'He chong chuan'
    e.definition.entities.any? { |c| has_bag?(c, depth - 1) }
  end

  # tìm mọi "He chong chuan" đang hiện, trả về [[nhóm, phép biến đổi cha]] theo toạ độ cục bộ của bản chép
  def self.find_chuan(ents, tr, out, depth = 5)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      if c.name.to_s == 'He chong chuan'
        out << [c, tr]
      else
        find_chuan(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # tìm bao cát cũ: [nhóm, phép biến đổi] để lấy mẫu + cỡ
  def self.find_bags(ents, tr, out, depth = 5)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        out << [c, tr]
      else
        find_bags(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # ẩn bao cũ (không xoá), tách riêng từng nấc để không ảnh hưởng phương án gốc
  def self.hide_bags(e)
    e.make_unique
    e.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end
  end

  def self.verts(g, tr)
    pts = []
    g.definition.entities.grep(Sketchup::Face).each { |f| f.vertices.each { |v| pts << (tr * g.transformation) * v.position } }
    pts.uniq
  end

  # chân xiên của một khung: thanh có chênh cao lớn nhất; trả về {foot, top, n, s, f, floor}
  def self.leg_of(frame, tr)
    w = tr * frame.transformation
    best = nil
    allz = []
    frame.definition.entities.each do |b|
      next unless group?(b) && !b.hidden?
      vs = verts(b, w)
      next if vs.size < 4
      zs = vs.map(&:z)
      allz.concat(zs)
      span = zs.max - zs.min
      best = [span, vs] if best.nil? || span > best[0]
    end
    return nil unless best && best[0] > 0.1.m
    vs = best[1]
    zmin = vs.map(&:z).min
    zmax = vs.map(&:z).max
    lo = vs.select { |p| p.z < zmin + 0.01.m }
    hi = vs.select { |p| p.z > zmax - 0.01.m }
    foot = Geom::Point3d.new(lo.sum(&:x) / lo.size, lo.sum(&:y) / lo.size, zmin)
    top = Geom::Point3d.new(hi.sum(&:x) / hi.size, hi.sum(&:y) / hi.size, zmax)
    d = Geom::Vector3d.new(foot.x - top.x, foot.y - top.y, 0)
    return nil if d.length < 0.05.m
    n = d.normalize
    f = best[0] / 3.52 # chân xiên cao 3,52 khi hệ số = 1 (cao khung 4,19)
    { foot: foot, top: top, n: n, s: Geom::Vector3d.new(-n.y, n.x, 0), f: f, floor: allz.min - 0.05 * f }
  end

  # bao tự vẽ (khi chưa có mẫu): khối 8 cạnh, đáy to, miệng túm
  def self.draw_bag(ents, r, mat)
    ring = lambda do |rad, z|
      (0...8).map { |i| Geom::Point3d.new(rad * Math.cos(i * Math::PI / 4), rad * Math.sin(i * Math::PI / 4), z) }
    end
    rings = [ring.call(r * 0.8, 0), ring.call(r, r * 0.6), ring.call(r * 0.35, r * 1.8), ring.call(r * 0.5, r * 2.1)]
    g = ents.add_group
    g.entities.add_face(rings[0])
    g.entities.add_face(rings[-1])
    rings.each_cons(2) { |a, b| 8.times { |i| g.entities.add_face(a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]) } }
    g.material = mat
    g
  end

  def self.put_bag(ents, sample, len, at, yaw, tilt_axis, tilt, zbottom, mat)
    if sample
      box = sample.bounds
      k = len / [box.width, box.height, box.depth].max.to_f
      c = box.center
      t = Geom::Transformation.translation([at.x, at.y, at.z]) *
          Geom::Transformation.rotation([0, 0, 0], Geom::Vector3d.new(0, 0, 1), yaw) *
          Geom::Transformation.scaling(k) *
          Geom::Transformation.translation([-c.x, -c.y, -box.min.z])
      one = ents.add_instance(sample, t)
    else
      one = draw_bag(ents, len * 0.3, mat)
      one.transform!(Geom::Transformation.translation([at.x, at.y, at.z]) *
                     Geom::Transformation.rotation([0, 0, 0], Geom::Vector3d.new(0, 0, 1), yaw))
    end
    one.name = 'Bao cat tren khung'
    one.transform!(Geom::Transformation.rotation(at, tilt_axis, tilt)) if tilt.abs > 1e-6
    one.transform!(Geom::Transformation.translation([0, 0, zbottom - one.bounds.min.z]))
    one
  end

  def self.build(model, src, rnd)
    # bản chép kế bên (cùng toạ độ, dịch ngang theo hàng, không đè nhóm nào đang hiện)
    b = src.bounds
    dx = b.width * 1.15
    60.times do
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
    copy.name = "#{src.name.to_s.empty? ? 'Phuong an' : src.name} + bao cat"
    decorate(model, copy, rnd)
  end

  # đặt bao cát lên mọi khung chuẩn trong bản chép `copy` (copy phải là group riêng, đã make_unique)
  def self.decorate(model, copy, rnd)
    chuan = []
    find_chuan(copy.definition.entities, Geom::Transformation.new, chuan)
    legs = []
    chuan.each do |inst, tr|
      w = tr * inst.transformation
      frames = inst.definition.entities.select { |c| group?(c) && !c.hidden? && c.name.to_s =~ /\AChong \d+\z/ }
      frames.sort_by { |c| c.name.to_s[/\d+/].to_i }.each do |fr|
        l = leg_of(fr, w)
        legs << l if l
      end
    end
    return "#{copy.name}: không tìm được chân xiên" if legs.empty?

    # cỡ + mẫu bao cũ
    olds = []
    find_bags(copy.definition.entities, Geom::Transformation.new, olds)
    sample = nil
    len = nil
    unless olds.empty?
      c, tr = olds.first
      sample = c.definition
      w = tr * c.transformation
      d = sample.bounds
      len = [d.width * w.xscale, d.height * w.yscale, d.depth * w.zscale].max
    end
    # ẩn bao cũ trong bản chép (không xoá)
    copy.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'He chong chuan'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end

    mat = model.materials['Bao cat'] || model.materials.add('Bao cat').tap { |m| m.color = Sketchup::Color.new(158, 140, 112) }
    bg = copy.definition.entities.add_group
    bg.name = 'Bao cat len khung'
    legs.each_with_index do |l, i|
      f = l[:f]
      lb = len || 0.22 * 4.19 * f
      lb = [[lb, 0.15 * 4.19 * f].max, 0.3 * 4.19 * f].min # giữ cỡ hợp lý so với khung
      hw = 0.22 * lb # nửa bề rộng bao theo hướng ra ngoài
      rail_top = l[:floor] + 0.24 * f
      spots(PATTERN[i % PATTERN.size]).each do |o, sd, level, tilt|
        out = (0.02 * f) + hw * o
        at = Geom::Point3d.new(l[:foot].x + l[:n].x * out + l[:s].x * sd * lb,
                               l[:foot].y + l[:n].y * out + l[:s].y * sd * lb, rail_top)
        yaw = Math.atan2(l[:s].y, l[:s].x) + rnd.rand(-0.15..0.15)
        yaw -= Math::PI / 2 if sample && sample.bounds.width < sample.bounds.height
        zb = rail_top + (level > 0 ? 0.30 * lb * level : 0.0)
        one = put_bag(bg.entities, sample, lb, at, yaw, l[:s], tilt, zb, mat)
      end
    end
    "#{copy.name}: #{legs.size} chân, #{bg.entities.size} bao"
  end

end

module PhucPhuongAnMoi
  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    cl = PhucKhungChuan.tim_pa(model)
    fallback = []
    if cl.empty?
      # không còn phương án gốc: dùng phương án đã có khung chuẩn (nếu có) để đặt bao
      fallback = model.entities.to_a.select { |e| PhucBaoCat.group?(e) && !e.hidden? && !e.get_attribute(PhucBaoCat::TAG, 'ban') && PhucBaoCat.has_chuan?(e) }
    end
    if cl.empty? && fallback.empty?
      return UI.messagebox('Không thấy hệ chống chữ A nào trong model (nhóm cấp ngoài, đang hiện). Không cần chọn gì; chụp màn hình Outliner gửi Claude.')
    end
    got = UI.inputbox(['Hệ số tỉ lệ khung (1 = đúng tỉ lệ chuẩn)', 'Khung đều khoảng cách (1 = có, 0 = không)'],
                      [1.0, 1], 'Khung chuẩn + bao cát (tự làm hết)')
    return unless got
    o = got[0].to_f
    o = 1.0 if o <= 0
    model.start_operation('Phuong an moi khung chuan + bao cat', true)
    kq = []
    begin
      [PhucKhungChuan::TAG, PhucBaoCat::TAG].each do |tag|
        model.entities.to_a.each { |e| e.erase! if e.valid? && PhucKhungChuan.group?(e) && e.get_attribute(tag, 'ban') }
      end
      rnd = Random.new(7)
      PhucKhungChuan.copies.clear
      cl.each do |sel|
        r = PhucKhungChuan.build(model, sel, o, got[1].to_i)
        raise 'không dựng được khung chuẩn' if r.nil?
        kq << r
      end
      PhucKhungChuan.copies.each { |c| kq << PhucBaoCat.decorate(model, c, rnd) }
      fallback.each { |s| kq << PhucBaoCat.build(model, s, rnd) }
      model.commit_operation
    rescue StandardError => err
      model.abort_operation
      return UI.messagebox("Lỗi: #{err.message}\n#{err.backtrace.first(3).join("\n")}\nChụp gửi Claude.")
    end
    model.selection.clear
    UI.messagebox("Xong, một lần chạy (không cần chọn gì):\n#{kq.join("\n")}\nPhương án gốc không đổi; khung cũ và bao cũ trong bản mới chỉ bị ẩn. Chạy lại sẽ thay các bản này. Chưa vừa ý thì Ctrl+Z.")
  end
end

if defined?(Sketchup)
  PhucPhuongAnMoi.start
else
  puts PhucKhungChuan.tu_kiem && PhucBaoCat.tu_kiem ? 'tự kiểm OK' : 'tự kiểm LỖI'
end
