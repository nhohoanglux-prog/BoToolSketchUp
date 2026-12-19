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
  # thứ tự bao quanh một chân: giữa, bên phải, chồng lên (tựa chân), bên trái
  # (out = theo nửa bề rộng bao, side = theo chiều dài bao L, level = số bao dưới, tilt = nghiêng)
  SPOTS = [[1.0, 0.0, 0, 0.0], [1.0, 0.62, 0, 0.0], [1.05, 0.30, 1, -0.18], [1.0, -0.62, 0, 0.0]].freeze

  def self.spots(n)
    SPOTS.first([[n, 1].max, 4].min)
  end

  # chia N bao cho L chân, mỗi chân 1..4 bao
  def self.chia(n, l)
    return [] if l < 1
    base = n / l
    out = Array.new(l, base)
    (n % l).times { |i| out[i] += 1 }
    out.map { |c| [[c, 1].max, 4].min }
  end

  def self.tu_kiem
    raise 'spots' unless spots(3).size == 3 && spots(1).size == 1 && spots(9).size == 4
    raise 'chia' unless chia(7, 3) == [3, 2, 2] && chia(2, 3) == [1, 1, 1] && chia(20, 3) == [4, 4, 4]
    true
  end

  def self.group?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.faces_of(e)
    e.definition.entities.grep(Sketchup::Face)
  end

  # vật liệu bao cát: ảnh vân "sandbag", hoặc tên _21 / zparty40 / Bao cat
  def self.sand_mat?(m)
    return false unless m
    n = m.name.to_s
    return true if n =~ /sandbag|zparty|\A_21\z|\ABao cat/i
    f = m.texture && m.texture.filename.to_s
    !!(f && f =~ /sandbag/i)
  end

  # "bao" = nhóm lá (có mặt trực tiếp) mang vật liệu bao cát, hoặc tên mẫu cũ
  def self.bag?(e)
    return false unless group?(e) && !e.hidden?
    n = e.name.to_s
    return false if n == 'He chong chuan' || n == 'Bao cat len khung'
    return true if n == 'Bao cat that' || n.start_with?('Bao cat tren')
    fs = faces_of(e)
    return false if fs.size < 8
    return true if sand_mat?(e.material) || e.definition.name.to_s =~ /\AComponent[#_]35/
    fs.first(30).any? { |f| sand_mat?(f.material) || sand_mat?(f.back_material) }
  end

  def self.has_bag?(e, depth = 6)
    return false if depth < 0 || !group?(e) || e.hidden?
    return false if e.name.to_s == 'Bao cat len khung'
    return true if bag?(e)
    e.definition.entities.any? { |c| has_bag?(c, depth - 1) }
  end

  # mọi bao lá còn hiện: [[nhóm, phép biến đổi so với bản chép]]
  def self.find_bags(ents, tr, out, depth = 6)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        out << [c, tr]
      else
        find_bags(c.definition.entities, tr * c.transformation, out, depth - 1)
      end
    end
  end

  # ẩn bao cũ (không xoá), tách riêng từng nấc để không ảnh hưởng bản gốc
  def self.hide_bags(e)
    e.make_unique
    e.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end
  end

  # thanh gỗ lá: nhóm có 5-40 mặt trực tiếp, không phải bao; trả [{vs: các đỉnh theo toạ độ bản chép, zs, ...}]
  def self.find_bars(ents, tr, out, depth = 8)
    return if depth < 0
    ents.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      w = tr * c.transformation
      fs = faces_of(c)
      if fs.size.between?(5, 40) && !bag?(c)
        vs = fs.flat_map { |f| f.vertices.map { |v| w * v.position } }.uniq
        zs = vs.map(&:z)
        out << { vs: vs, zmin: zs.min, zmax: zs.max, wood: fs.any? { |f| f.material && f.material.name.to_s =~ /go|wood/i } || (c.material && c.material.name.to_s =~ /go|wood/i) }
      end
      find_bars(c.definition.entities, w, out, depth - 1)
    end
  end

  # chân xiên = thanh nghiêng (cao chênh lớn, vươn ngang 0,2-1,2 lần chênh cao) dài nhất; không dựa vào tên nhóm
  def self.legs_of(bars)
    cands = bars.select do |b|
      span = b[:zmax] - b[:zmin]
      lo = b[:vs].select { |p| p.z < b[:zmin] + 0.01.m }
      hi = b[:vs].select { |p| p.z > b[:zmax] - 0.01.m }
      next false if span < 0.5.m || lo.empty? || hi.empty?
      foot = Geom::Point3d.new(lo.sum(&:x) / lo.size, lo.sum(&:y) / lo.size, b[:zmin])
      top = Geom::Point3d.new(hi.sum(&:x) / hi.size, hi.sum(&:y) / hi.size, b[:zmax])
      h = Math.hypot(foot.x - top.x, foot.y - top.y)
      next false unless h >= 0.2 * span && h <= 1.2 * span
      b[:foot] = foot
      b[:top] = top
      b[:h] = h
      true
    end
    return [] if cands.empty?
    wood = cands.select { |b| b[:wood] }
    cands = wood unless wood.empty?
    zmax = cands.map { |b| b[:zmax] - b[:zmin] }.max
    legs = cands.select { |b| b[:zmax] - b[:zmin] >= 0.8 * zmax }
    legs.map do |b|
      d = Geom::Vector3d.new(b[:foot].x - b[:top].x, b[:foot].y - b[:top].y, 0)
      n = d.normalize
      { foot: b[:foot], top: b[:top], n: n, s: Geom::Vector3d.new(-n.y, n.x, 0), span: zmax }
    end
  end

  # mặt đáy gần chân (sàn) và đỉnh thanh sàn gần chân nếu có
  def self.base_z(leg, bars)
    near = bars.select { |b| b[:vs].any? { |p| Math.hypot(p.x - leg[:foot].x, p.y - leg[:foot].y) < leg[:span] * 0.6 } }
    floor = near.map { |b| b[:zmin] }.min || leg[:foot].z
    rails = near.select do |b|
      (b[:zmax] - b[:zmin]) < 0.1 * leg[:span] && (b[:zmax] - floor) < 0.2 * leg[:span] &&
        b[:vs].any? { |p| Math.hypot(p.x - leg[:foot].x, p.y - leg[:foot].y) < leg[:span] * 0.2 }
    end
    rails.empty? ? floor : rails.map { |b| b[:zmax] }.max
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

  # chép src thành bản mới kế bên (không đè) rồi đặt bao lên các chân
  def self.build(model, src, rnd)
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
    copy.name = "#{src.name.to_s.empty? ? src.definition.name : src.name} + bao cat"
    decorate(model, copy, rnd)
  end

  # đặt bao cát lên mọi chân xiên trong bản chép `copy` (group riêng, đã make_unique)
  def self.decorate(model, copy, rnd)
    id = Geom::Transformation.new
    bars = []
    find_bars(copy.definition.entities, id, bars)
    legs = legs_of(bars)
    return "#{copy.name}: KHÔNG nhận ra chân xiên (#{bars.size} thanh gỗ lá). Chụp thông báo này gửi Claude." if legs.empty?
    legs.sort_by! { |l| [(l[:foot].x * l[:s].x + l[:foot].y * l[:s].y).round(2), l[:foot].z] }

    olds = []
    find_bags(copy.definition.entities, id, olds)
    sample = nil
    len = nil
    unless olds.empty?
      c, tr = olds.first
      sample = c.definition
      w = tr * c.transformation
      d = sample.bounds
      len = [d.width * w.xscale, d.height * w.yscale, d.depth * w.zscale].max
    end
    n_old = olds.size
    copy.definition.entities.to_a.each do |c|
      next unless group?(c) && !c.hidden?
      next if c.name.to_s == 'Bao cat len khung'
      if bag?(c)
        c.hidden = true
      elsif has_bag?(c)
        hide_bags(c)
      end
    end

    mat = model.materials['Bao cat'] || model.materials.add('Bao cat').tap { |m| m.color = Sketchup::Color.new(158, 140, 112) }
    counts = n_old > 0 ? chia(n_old, legs.size) : legs.each_index.map { |i| [3, 2, 1][i % 3] }
    bg = copy.definition.entities.add_group
    bg.name = 'Bao cat len khung'
    legs.each_with_index do |l, i|
      lb = len || 0.26 * l[:span]
      lb = [[lb, 0.12 * l[:span]].max, 0.35 * l[:span]].min
      hw = 0.22 * lb
      zb0 = base_z(l, bars)
      spots(counts[i]).each do |o, sd, level, tilt|
        out = 0.02 * l[:span] + hw * o
        at = Geom::Point3d.new(l[:foot].x + l[:n].x * out + l[:s].x * sd * lb,
                               l[:foot].y + l[:n].y * out + l[:s].y * sd * lb, zb0)
        yaw = Math.atan2(l[:s].y, l[:s].x) + rnd.rand(-0.15..0.15)
        yaw -= Math::PI / 2 if sample && sample.bounds.width < sample.bounds.height
        zb = zb0 + (level > 0 ? 0.30 * lb * level : 0.0)
        put_bag(bg.entities, sample, lb, at, yaw, l[:s], tilt, zb, mat)
      end
    end
    "#{copy.name}: #{legs.size} chân, #{bg.entities.size} bao (bao cũ trong bản: #{n_old}, #{sample ? 'dùng mẫu có sẵn' : 'bao tự vẽ'})"
  end

  # --- tìm phương án cần xếp: không chọn gì ---
  def self.c49?(e)
    group?(e) && !e.hidden? && !e.get_attribute(TAG, 'ban') && e.definition.name.to_s =~ /\AComponent[#_ ]?49\b/
  end

  def self.find49(model)
    model.entities.to_a.select { |e| c49?(e) }
  end

  # nếu mô hình chưa có Component#49 thì nạp từ file Component_49.skp trong Tải về / Desktop / Documents
  def self.load49_file
    home = ENV['USERPROFILE'] || Dir.home
    %w[Downloads Desktop Documents].any? { |d| !Dir.glob(File.join(home, d, 'Component[#_]49*.skp')).empty? }
  end

  def self.load49(model)
    home = ENV['USERPROFILE'] || Dir.home
    dirs = %w[Downloads Desktop Documents].map { |d| File.join(home, d) }
    files = dirs.flat_map { |d| Dir.glob(File.join(d, 'Component[#_]49*.skp')) }.sort_by { |f| File.mtime(f) }
    return nil if files.empty?
    df = model.definitions.load(files.last)
    return nil unless df
    b = Geom::BoundingBox.new
    model.entities.each { |e| b.add(e.bounds) if group?(e) && !e.hidden? }
    right = b.empty? ? 0 : b.max.x
    inst = model.entities.add_instance(df, Geom::Transformation.translation([right + df.bounds.width * 0.15 - df.bounds.min.x, 0, 0]))
    inst.make_unique
    inst.set_attribute(TAG, 'ban', true)
    inst.name = 'Component#49 + bao cat'
    inst
  end

  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    srcs = find49(model)
    loaded = nil
    if srcs.empty?
      loaded = nil
      model.start_operation('Bao cat len khung', true)
      model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
      loaded = load49(model)
      model.abort_operation
    end
    if srcs.empty? && loaded.nil?
      return UI.messagebox('Không thấy Component#49 trong mô hình và không có file Component_49.skp trong Tải về / Desktop / Documents.\nKhông cần chọn gì: để file Component_49.skp vào thư mục Tải về rồi chạy lại.')
    end
    model.start_operation('Bao cat len khung', true)
    kq = []
    begin
      model.entities.to_a.each { |e| e.erase! if e.valid? && group?(e) && e.get_attribute(TAG, 'ban') }
      rnd = Random.new(7)
      if srcs.empty?
        inst = load49(model)
        kq << decorate(model, inst, rnd)
      else
        srcs.each { |s| kq << build(model, s, rnd) }
      end
      model.commit_operation
    rescue StandardError => err
      model.abort_operation
      return UI.messagebox("Lỗi: #{err.message}\n#{err.backtrace.first(3).join("\n")}\nChụp gửi Claude.")
    end
    model.selection.clear
    UI.messagebox("Đã đặt bao cát lên chân khung (tự tìm Component#49, không cần chọn gì):\n#{kq.join("\n")}\nBản gốc không đổi; bao cũ trong bản mới chỉ bị ẩn. Chạy lại sẽ thay bản này. Chưa vừa ý thì Ctrl+Z.")
  end
end

module PhucPhuongAnMoi
  def self.start
    model = Sketchup.active_model
    model.close_active while model.active_path
    # ƯU TIÊN: Component#49 (phương án Nho chỉ ra, có khung riêng của Nho): chỉ đặt bao cát lên chân khung có sẵn
    if !PhucBaoCat.find49(model).empty? || PhucBaoCat.load49_file
      return PhucBaoCat.start
    end
    cl = PhucKhungChuan.tim_pa(model)
    fallback = []
    if cl.empty?
      return UI.messagebox('Không thấy Component#49 (và không có file Component_49.skp trong Tải về / Desktop / Documents) và không thấy hệ chống chữ A nào. Không cần chọn gì; chụp màn hình Outliner gửi Claude.')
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
