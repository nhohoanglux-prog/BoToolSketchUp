# encoding: UTF-8
# LENH: ĐẶT TÊN TẤM TƯỜNG bằng tay (v4.2, 2026-12-21). Dùng khi dien_tich_tuong.rb ghi '?k'. File tự chạy một mình.
# (cùng mã với dien_tich_tuong.rb, chỉ khác dòng cuối)
# Thả file vào SketchUp. Không cần chọn gì. Ctrl+Z = 1 bước trả lại. Xoá hết chú thích: file xoa_chu_thich_tuong.rb
#
# QUY TẮC CỨNG CỦA PHÚC: TƯỜNG CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG.
#  - Tool CHỈ ĐỌC tường. Chữ 3D diện tích nằm trong MỘT group riêng "Chú thích diện tích tường"
#    (mỗi dòng chữ 1 group con). Trước/sau so từng tường: số mặt, cạnh, diện tích, vị trí, hộp bao.
#
# CHỈ LÀM VỚI TẤM TƯỜNG TRONG SUỐT ĐÃ TÁCH VÀ ĐẶT TÊN (A1, A2, B1...). Không quét "mọi thứ":
#  Tấm tường = group/component DẠNG TẤM (dày <= 0,6 m, rộng >= 0,5 m)
#              + vật liệu TRONG SUỐT (alpha < 0,98) ở mặt lớn hoặc ở chính group
#              + có CHỮ TÊN 3D (group/component nhỏ, phẳng) nằm trong tấm hoặc nằm sát mặt tấm.
#  Thiếu một trong ba thì bỏ qua (nhà máy, cây, kính cửa... không bị đụng). Quá 80 tấm thì DỪNG, không ghi gì.
# CHỮ DIỆN TÍCH = chữ 3D Montserrat đậm, cao 30% chữ tên, đặt NGAY DƯỚI chữ tên, cùng hướng đọc với chữ tên:
#    "10.35 m2 - 200 mm" (diện tích phía lớn hơn - độ dày). Tấm tách ra và tấm tại chỗ đều có chữ (mỗi tấm 1 dòng).
# DIỆN TÍCH = tổng mặt cùng hướng với mặt lớn nhất, lấy PHÍA LỚN HƠN (dự trù hao hụt); mặt cạnh dày bị bỏ qua (có ghi).
# TÊN TẤM (v4), thử theo thứ tự: (1) tên Phúc đã đặt bằng dat_ten_tuong.rb (lưu ở THUỘC TÍNH MÔ HÌNH, không ghi vào tường),
#   (2) tên group, (3) TỰ NHẬN DẠNG chữ 3D: so hình các nét chữ (tỉ lệ rộng/cao, số lỗ, độ đặc) với chữ Montserrat/Arial
#   do chính SketchUp tạo ra (SUY LUẬN: chưa kiểm với font thật của Phúc), (4) không chắc thì "?k".
#   Tấm tách ra và tấm tại chỗ cùng diện tích + độ dày được GHÉP CẶP: một tấm đã nhận ra tên thì tấm kia lấy chung.
# shortcut: nhận diện "trong suốt + chữ tên" là SUY LUẬN từ ảnh; khung chữ lấy theo trục của chữ tên; CHƯA chạy trên SketchUp thật.
require 'tmpdir'

module PhucDienTichTuong
  TAG = 'PhucDienTich'.freeze
  GR_NAME = 'Chú thích diện tích tường'.freeze
  M2 = 0.0254 * 0.0254
  MAX_NUT = 30_000
  MAX_TUONG = 80

  def self.re_name
    /\A\s*(?:t.{1,3}ng\s+)?([A-Za-z])\s*[-_. ]?\s*(\d*)\s*(?:[^A-Za-z0-9].*)?\z/
  end

  def self.fmt(a)
    format('%.2f', a).tr('.', ',')
  end

  def self.fmt_dot(a)
    format('%.2f', a)
  end

  def self.container?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  def self.ents(e)
    e.is_a?(Sketchup::Group) ? e.entities : e.definition.entities
  end

  def self.part_name(e)
    n = e.name.to_s.strip
    n = e.definition.name.to_s.strip if n.empty? && e.is_a?(Sketchup::ComponentInstance)
    n
  end

  def self.ten_chuan(str)
    m = re_name.match(str.to_s.strip)
    m ? "#{m[1].upcase}#{m[2]}" : nil
  end

  def self.an?(e)
    e.hidden? || (e.layer && !e.layer.visible?)
  end

  def self.chu_thich?(e)
    container?(e) && e.get_attribute(TAG, 'nhom')
  end

  def self.dims(e, world)
    bb = e.definition.bounds
    [bb.width * world.xscale, bb.height * world.yscale, bb.depth * world.zscale].map { |v| v.abs * 0.0254 }.sort
  end

  # ---- chữ tên 3D: group/component nhỏ (<= 1 m), có mặt, phẳng (mỏng nhất <= 0,1 m)
  def self.chu_ten?(c, tr)
    return false unless container?(c)
    return false if an?(c) || chu_thich?(c)
    d = dims(c, tr * c.transformation)
    d[2] <= 1.0 && d[2] > 0.0 && d[0] <= 0.1 && ents(c).any? { |x| x.is_a?(Sketchup::Face) || container?(x) }
  end

  # trả [chữ_tên, world_của_chữ] hoặc nil. Tìm trong tường rồi tới các vật cùng cấp sát mặt tường.
  def self.tim_chu_ten(inst, world, parent_ents, parent_tr)
    best = nil
    ents(inst).each do |c|
      next unless chu_ten?(c, world)
      w = world * c.transformation
      sz = dims(c, w)[2]
      best = [c, w, sz] if best.nil? || sz > best[2]
    end
    return [best[0], best[1]] if best
    bb = inst.bounds
    lo = bb.min
    hi = bb.max
    pad = 0.05 / 0.0254
    parent_ents.each do |c|
      next if c.equal?(inst) || !chu_ten?(c, parent_tr)
      w = parent_tr * c.transformation
      p = w * c.definition.bounds.center
      next unless p.x >= lo.x - pad && p.x <= hi.x + pad && p.y >= lo.y - pad && p.y <= hi.y + pad && p.z >= lo.z - pad && p.z <= hi.z + pad
      sz = dims(c, w)[2]
      best = [c, w, sz] if best.nil? || sz > best[2]
    end
    best ? [best[0], best[1]] : nil
  end

  def self.alpha_of(mat)
    mat ? mat.alpha : 1.0
  end

  def self.co_mat?(e)
    ents(e).any? { |c| c.is_a?(Sketchup::Face) || (container?(c) && co_mat?(c)) }
  end

  def self.faces_of(entities, tr, out = [], depth = 0)
    entities.each do |e|
      if e.is_a?(Sketchup::Face)
        out << [e, tr]
      elsif container?(e) && depth < 6
        t = tr * e.transformation
        bb = e.definition.bounds
        to = [bb.width * t.xscale, bb.height * t.yscale, bb.depth * t.zscale].map { |v| v.abs * 0.0254 }.max
        next if to <= 1.0 # chữ 3D / chi tiết nhỏ nằm trên tường: không tính vào diện tích
        faces_of(ents(e), t, out, depth + 1)
      end
    end
    out
  end

  def self.trong_suot?(inst)
    return true if alpha_of(inst.material) < 0.98
    list = faces_of(ents(inst), Geom::Transformation.new)
    list.sort_by { |f, _t| -f.area }.first(4).any? do |f, _t|
      alpha_of(f.material) < 0.98 || alpha_of(f.back_material) < 0.98
    end
  end

  # st: {tuong: [[inst, world, ten, nguon, parent_ents, parent_tr]], thieu_chu: n, dac: n, seen: n}
  def self.quet(entities, tr, depth, st)
    entities.each do |e|
      next unless container?(e)
      return if st[:seen] > MAX_NUT
      st[:seen] += 1
      next if chu_thich?(e)
      if an?(e)
        next
      end
      t = tr * e.transformation
      d = dims(e, t)
      mong = d[0] <= 0.6 && d[1] >= 0.5 && d[2] <= 15
      if mong && co_mat?(e)
        if trong_suot?(e)
          chu = tim_chu_ten(e, t, entities, tr)
          if chu
            ten = ten_chuan(part_name(e)) || ten_chuan(part_name(chu[0]))
            st[:tuong] << [e, t, ten, ten ? 'tên group' : nil, chu, entities, tr]
            next
          else
            st[:thieu_chu] += 1
          end
        else
          st[:dac] += 1
        end
      end
      quet(ents(e), t, depth + 1, st) if depth < 3
    end
  end


  # ---------- nhận dạng chữ tên 3D (v4) ----------
  FONTS_REF = [['Montserrat', true], ['Montserrat', false], ['Arial', true], ['Arial', false]].freeze

  def self.glyph_sigs(entities, sx = 1.0, sy = 1.0)
    fs = entities.grep(Sketchup::Face).select { |f| f.normal.z.abs > 0.98 }
    return [] if fs.empty?
    zf = fs.map { |f| f.vertices.first.position.z }
    top = zf.max
    items = []
    fs.each_with_index do |f, i|
      next unless (zf[i] - top).abs < 1e-4
      pts = f.outer_loop.vertices.map(&:position)
      xs = pts.map { |q| q.x * sx }
      ys = pts.map { |q| q.y * sy }
      items << { x0: xs.min, x1: xs.max, y0: ys.min, y1: ys.max, a: f.area * sx * sy, h: f.loops.size - 1 }
    end
    items.sort_by! { |g| g[:x0] }
    merged = []
    items.each do |g|
      last = merged.last
      if last && g[:x0] <= last[:x1] + 1e-6
        last[:x1] = [last[:x1], g[:x1]].max
        last[:y0] = [last[:y0], g[:y0]].min
        last[:y1] = [last[:y1], g[:y1]].max
        last[:a] += g[:a]
        last[:h] += g[:h]
      else
        merged << g.dup
      end
    end
    merged.map do |g|
      w = g[:x1] - g[:x0]
      h = g[:y1] - g[:y0]
      next nil if w <= 0 || h <= 0
      { r: w / h, fill: g[:a] / (w * h), holes: g[:h] }
    end.compact
  end

  # bảng chữ chuẩn do SketchUp tự tạo (dựng tạm rồi huỷ thao tác, không để lại gì)
  def self.bang_chuan(model)
    chars = ('A'..'Z').to_a + ['i'] + ('0'..'9').to_a
    tab = {}
    model.start_operation('Bảng chữ chuẩn (tạm)', true)
    begin
      FONTS_REF.each do |font, bold|
        chars.each do |ch|
          g = model.entities.add_group
          g.entities.add_3d_text(ch, TextAlignLeft, font, bold, false, 1.0, 0.0, 0.0, true, 0.05)
          sg = glyph_sigs(g.entities)
          (tab[ch] ||= []) << sg.first if sg.size == 1
        end
      end
    ensure
      model.abort_operation
    end
    tab
  end

  def self.khoang(g, ref)
    2.0 * (g[:r] - ref[:r]).abs + 3.0 * (g[:fill] - ref[:fill]).abs + (g[:holes] == ref[:holes] ? 0.0 : 1.0)
  end

  # trả [ký tự, độ lệch, độ lệch của ký tự đứng nhì] cho 1 nét chữ; pos 0 = chữ cái, 1 = chữ số
  def self.doan_ky_tu(g, tab, pos)
    cand = tab.select { |ch, _v| pos.zero? ? ch !~ /\d/ : ch =~ /\d/ }
    sc = cand.map { |ch, refs| [ch, refs.map { |r| khoang(g, r) }.min] }.sort_by { |x| x[1] }
    return nil if sc.empty?
    [sc[0][0], sc[0][1], sc[1] ? sc[1][1] : 9.0]
  end

  def self.doc_ten_chu(chu, tab)
    c, w = chu
    sg = glyph_sigs(ents(c), w.xscale, w.yscale)
    return nil if sg.empty? || sg.size > 2
    out = ''
    worst = 0.0
    sg.each_with_index do |g, i|
      d = doan_ky_tu(g, tab, i)
      return nil unless d
      return nil if d[1] > 0.45 || d[2] - d[1] < 0.04
      out << d[0]
      worst = [worst, d[1]].max
    end
    ten = ten_chuan(out)
    ten ? [ten, worst] : nil
  end

  def self.khoa_ten(inst)
    inst.respond_to?(:persistent_id) ? "ten_#{inst.persistent_id}" : nil
  end

  def self.ten_da_dat(model, inst)
    k = khoa_ten(inst)
    k ? model.get_attribute(TAG, k) : nil
  end

  # gán tên: đã đặt -> tên group -> nhận dạng; ghép cặp theo (diện tích, độ dày); còn lại ?k
  def self.gan_ten(model, st)
    walls = st[:tuong]
    tab = nil
    walls.each do |w|
      dat = ten_da_dat(model, w[0])
      if dat && !dat.to_s.empty?
        w[2] = dat
        w[3] = 'Phúc đã đặt'
      end
    end
    walls.each do |w|
      next if w[2]
      tab ||= bang_chuan(model)
      r = doc_ten_chu(w[4], tab)
      if r
        w[2] = r[0]
        w[3] = format('nhận dạng chữ 3D (đoán, độ lệch %.2f)', r[1])
      end
    end
    # khoá cặp
    walls.each do |w|
      m = measure(w[0], w[1])
      w[7] = m ? [m[:area].round(2), m[:day] ? (m[:day] * 1000).round(-1) : 0] : nil
    end
    walls.group_by { |w| w[7] }.each do |k, grp|
      next if k.nil? || grp.size < 2
      names = grp.map { |w| w[2] }.compact.uniq
      if names.size == 1
        grp.each do |w|
          next if w[2]
          w[2] = names[0]
          w[3] = 'ghép cặp (cùng diện tích + độ dày)'
        end
      elsif names.size > 1
        # hai tên khác nhau trong cùng một cặp: giữ tên Phúc đặt, còn lại bỏ về ?k
        dat = grp.select { |w| w[3] == 'Phúc đã đặt' }.map { |w| w[2] }.uniq
        keep = dat.size == 1 ? dat[0] : nil
        grp.each do |w|
          next if w[3] == 'Phúc đã đặt'
          w[2] = keep
          w[3] = keep ? 'ghép cặp (theo tên Phúc đặt)' : nil
        end
      end
    end
    chua = walls.select { |w| w[2].nil? }
    chua.sort_by! do |w|
      c = w[1] * w[0].definition.bounds.center
      [(c.x * 0.0254).round(0), (c.y * 0.0254).round(1)]
    end
    chua.each_with_index do |w, i|
      w[2] = "?#{i + 1}"
      w[3] = 'chữ 3D (chưa nhận ra)'
    end
  end

  def self.geo_sig(entities)
    f = 0
    ed = 0
    a = 0.0
    walk = lambda do |es|
      es.each do |e|
        if e.is_a?(Sketchup::Face)
          f += 1
          a += e.area
        elsif e.is_a?(Sketchup::Edge)
          ed += 1
        elsif container?(e)
          walk.call(ents(e))
        end
      end
    end
    walk.call(entities)
    [f, ed, a.round(3)]
  end

  def self.full_sig(inst)
    bb = inst.bounds
    [geo_sig(ents(inst)), inst.transformation.to_a.map { |v| v.round(5) }, [bb.min.to_a, bb.max.to_a].flatten.map { |v| v.round(4) }, ents(inst).size]
  end

  # Tách các mặt thành KHỐI RỜI (liên thông qua cạnh chung, trong cùng một group/component).
  # Tấm gồm nhiều khối rời (vd. group chứa thêm một tấm khác) thì chỉ đo khối lớn nhất, phần còn lại ghi "bỏ qua".
  def self.khoi_roi(list)
    idx = {}
    list.each_with_index { |(f, _t), i| idx[f.entityID] = i }
    par = (0...list.size).to_a
    find = lambda do |x|
      while par[x] != x
        par[x] = par[par[x]]
        x = par[x]
      end
      x
    end
    list.each_with_index do |(f, t), i|
      f.edges.each do |ed|
        ed.faces.each do |g|
          j = idx[g.entityID]
          next if j.nil? || j == i || !list[j][1].equal?(t)
          par[find.call(i)] = find.call(j)
        end
      end
    end
    list.each_index.group_by { |i| find.call(i) }.values
  end

  def self.so_do(info, n0)
    pos = info.select { |i| i[3].dot(n0) > 0.98 }
    neg = info.select { |i| i[3].dot(n0) < -0.98 }
    sp = pos.inject(0.0) { |s, i| s + i[2] }
    sn = neg.inject(0.0) { |s, i| s + i[2] }
    [pos, neg, sp, sn]
  end

  # chỉ ĐỌC. Trả Hash hoặc nil
  def self.measure(inst, world)
    list = faces_of(ents(inst), Geom::Transformation.new)
    return nil if list.empty?
    info = list.map do |f, tr|
      w = world * tr
      n = f.normal.transform(w)
      n.normalize! if n.length > 0
      [f, tr, f.area(w) * M2, n]
    end
    tong = info.inject(0.0) { |t, i| t + i[2] }
    # chọn khối rời có mặt lớn nhất làm "tấm chính"
    comps = khoi_roi(list).map { |ix| ix.map { |i| info[i] } }
    comps.reject! { |c| c.empty? }
    main = comps.max_by do |c|
      b = c.max_by { |i| i[2] }
      so_do(c, b[3]).values_at(2, 3).max
    end
    best = main.max_by { |i| i[2] }
    return nil if best[2] <= 0
    n0 = best[3]
    pos, neg, sp, sn = so_do(main, n0)
    off = lambda do |i|
      q = (world * i[1]) * i[0].vertices.first.position
      n0.dot(Geom::Vector3d.new(q.x, q.y, q.z)) * 0.0254
    end
    lon = lambda { |set| set.select { |i| i[2] >= 0.5 * best[2] } }
    op = lon.call(pos).map(&off)
    on = lon.call(neg).map(&off)
    day = nil
    deu = true
    if !op.empty? && !on.empty?
      day = (off.call(pos.max_by { |i| i[2] }) - off.call(neg.max_by { |i| i[2] })).abs
      deu = (op.max - op.min) < 0.002 && (on.max - on.min) < 0.002
    end
    chinh = main.inject(0.0) { |t, i| t + i[2] }
    roi = tong - chinh
    { day: day, deu: deu, n0: n0, pos: sp, neg: sn, bo: chinh - sp - sn, roi: roi, nkhoi: comps.size, area: [sp, sn].max, faces: info.size }
  end

  def self.day_txt(m)
    return '' if m[:day].nil?
    " - #{(m[:day] * 1000).round} mm"
  end

  # Khung đặt chữ dưới chữ tên. Trả [origin, xa, ya, za, cao_chu_ten_m, ghi_chu]
  def self.khung(chu, wall_world, n0)
    c, w = chu
    bb = c.definition.bounds
    xa = Geom::Vector3d.new(1, 0, 0).transform(w)
    ya = Geom::Vector3d.new(0, 1, 0).transform(w)
    za = Geom::Vector3d.new(0, 0, 1).transform(w)
    [xa, ya, za].each { |v| v.normalize! if v.length > 0 }
    ex = bb.width * w.xscale * 0.0254
    ey = bb.height * w.yscale * 0.0254
    ez = bb.depth * w.zscale * 0.0254
    mx = (bb.min.x + bb.max.x) / 2.0
    ctr_w = w * bb.center
    if ez <= ex * 0.9 && ez <= ey * 0.9
      det = xa.cross(ya).dot(za)
      zbase = bb.min.z
      # chữ tên bị lật gương (det < 0): chữ tên đọc đúng từ phía -za; chữ mới phải đọc đúng từ CÙNG phía đó
      # => giữ nguyên xa, ya và lấy z' = xa x ya (= -za), đáy đặt ở mặt max z để chữ dày vào trong bề dày chữ tên
      zbase = bb.max.z if det < 0
      base = w * Geom::Point3d.new(mx, bb.min.y, zbase)
      [base, xa, ya, xa.cross(ya), ey, det < 0 ? 'theo trục chữ tên (chữ tên lật gương, đã xử lý)' : 'theo trục chữ tên']
    else
      # dự phòng: chữ tên không nằm phẳng theo trục riêng => dựng khung theo mặt tường
      za = n0.clone
      wc = wall_world * Geom::Point3d.new(0, 0, 0)
      v = Geom::Vector3d.new(ctr_w.x - wc.x, ctr_w.y - wc.y, ctr_w.z - wc.z)
      za.reverse! if v.length > 0 && v.dot(za) < 0
      xa = Geom::Vector3d.new(0, 0, 1).cross(za)
      xa = Geom::Vector3d.new(1, 0, 0).cross(za) if xa.length < 1e-6
      xa.normalize!
      ya = za.cross(xa)
      ya.normalize!
      h = [ex, ey, ez].sort[1]
      base = doi(ctr_w, ya, -(h / 2.0) / 0.0254)
      [base, xa, ya, za, h, 'dự phòng theo mặt tường (suy luận)']
    end
  end

  # dời điểm p theo hướng v một đoạn d (inch, âm = ngược hướng)
  def self.doi(p, v, d)
    return p if d.abs < 1e-9
    vv = v.clone
    vv.length = d.abs
    vv.reverse! if d < 0
    p.offset(vv)
  end

  def self.nhom(model)
    model.entities.grep(Sketchup::Group).select { |g| g.get_attribute(TAG, 'nhom') }
  end

  def self.tim_tuong(model)
    st = { tuong: [], thieu_chu: 0, dac: 0, seen: 0 }
    quet(model.entities, Geom::Transformation.new, 0, st)
    # bỏ tấm không đo được diện tích (không có mặt) hoặc < 0,3 m2: thường là kính/chi tiết, KHÔNG phải tường tách
    st[:khong_do] = 0
    st[:tuong].select! do |w|
      m = measure(w[0], w[1])
      ok = m && m[:area] >= 0.3
      st[:khong_do] += 1 unless ok
      ok
    end
    st[:tuong].each { |w| w[2] = ten_chuan(part_name(w[0])) || ten_chuan(part_name(w[4][0])); w[3] = w[2] ? 'tên group' : nil }
    gan_ten(model, st)
    st
  end

  def self.ghi_chu_3d(gr, text, org, xa, ya, za, cao_m)
    sub = gr.entities.add_group
    h = cao_m / 0.0254
    ext = [[h * 0.15, 0.5 / 25.4].max, 3.0 / 25.4].min
    sub.entities.add_3d_text(text, TextAlignCenter, 'Montserrat', true, false, h, 0.0, 0.0, true, ext)
    sub.transformation = Geom::Transformation.axes(org, xa, ya, za)
    sub
  end


  # ---- đặt tên tay: chạy dat_ten_tuong.rb. Tên lưu ở thuộc tính MÔ HÌNH (không ghi vào tường) ----
  def self.dat_ten
    model = Sketchup.active_model
    st = tim_tuong(model)
    walls = st[:tuong]
    if walls.empty?
      UI.messagebox('Không thấy tấm tường trong suốt có chữ tên nào.')
      return
    end
    nhom_cap = walls.group_by { |w| w[7] || w[0].object_id }.values
    cho = nhom_cap.select { |g| g.any? { |w| w[3] != 'Phúc đã đặt' } }
    if cho.empty?
      UI.messagebox('Mọi tấm đều đã có tên Phúc đặt.')
      return
    end
    r = UI.messagebox("Có #{cho.size} cặp/tấm chưa chắc tên (tổng #{walls.size} tấm).\nTool lần lượt phóng tới từng tấm, bạn gõ tên (vd A2). Tấm cùng diện tích + độ dày được hỏi một lần cho cả cặp.\nTấm đang hỏi được CHỌN (tô sáng). Để trống + OK = bỏ qua tấm đó, Hủy = dừng (tên đã đặt vẫn được lưu). Tường KHÔNG bị đụng (tên lưu trong thuộc tính mô hình).", MB_OKCANCEL)
    return if r == IDCANCEL
    view = model.active_view
    cam = view.camera
    saved = [cam.eye, cam.target, cam.up]
    dem = 0
    model.start_operation('Đặt tên tấm tường', true)
    begin
      cho.each_with_index do |grp, i|
        begin
          view.zoom(grp.map { |w| w[0] })
        rescue StandardError
          nil
        end
        begin
          model.selection.clear
          grp.each { |w| model.selection.add(w[0]) }
        rescue StandardError
          nil
        end
        goi_y = grp.map { |w| w[2] }.find { |n| !n.to_s.start_with?('?') }.to_s
        ket = UI.inputbox(["Tên (#{i + 1}/#{cho.size}; trống=bỏ qua, Hủy=dừng)"], [goi_y], "Đặt tên: #{format('%.2f', grp[0][7] ? grp[0][7][0] : 0)} m2")
        break unless ket
        ten = ket[0].to_s.strip
        next if ten.empty?
        grp.each do |w|
          k = khoa_ten(w[0])
          next unless k
          model.set_attribute(TAG, k, ten_chuan(ten) || ten)
          dem += 1
        end
      end
      model.commit_operation
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
    ensure
      begin
        cam.set(saved[0], saved[1], saved[2])
        model.selection.clear
      rescue StandardError
        nil
      end
    end
    UI.messagebox("Đã lưu tên cho #{dem} tấm. Chạy lại dien_tich_tuong.rb để ghi diện tích.")
  end

  def self.run
    model = Sketchup.active_model
    st = tim_tuong(model)
    walls = st[:tuong]
    if walls.empty?
      UI.messagebox("Không thấy tấm tường trong suốt có chữ tên nào (đã duyệt #{st[:seen]} group/component).\n" \
                    "Tấm mỏng trong suốt nhưng thiếu chữ tên: #{st[:thieu_chu]}.\nTấm mỏng không trong suốt: #{st[:dac]}.\n" \
                    "Không ghi gì vào mô hình. Gửi mình ảnh/tên một tấm tường (A1...) để chỉnh cách nhận diện.")
      return
    end
    if walls.size > MAX_TUONG
      UI.messagebox("Tìm thấy #{walls.size} tấm (> #{MAX_TUONG}): có vẻ nhận nhầm. DỪNG, không ghi gì.")
      return
    end
    r = UI.messagebox("Tìm thấy #{walls.size} tấm tường trong suốt có chữ tên.\nGhi diện tích bằng chữ 3D ngay dưới chữ tên?\n(Tường không bị đụng; Ctrl+Z để trả lại.)", MB_OKCANCEL)
    return if r == IDCANCEL

    rows = []
    loi = []
    truoc = walls.map { |w| full_sig(w[0]) }
    model.start_operation('Ghi diện tích tường (chữ 3D)', true)
    begin
      nhom(model).each(&:erase!)
      gr = model.entities.add_group
      gr.name = GR_NAME
      gr.set_attribute(TAG, 'nhom', true)
      tag = model.layers[GR_NAME] || model.layers.add(GR_NAME)
      gr.layer = tag
      walls.each_with_index do |(inst, world, name, nguon, chu, _pe, _pt), i|
        Sketchup.status_text = "Diện tích tường #{i + 1}/#{walls.size}: #{name}"
        m = measure(inst, world)
        if m.nil?
          loi << "#{name}: không có mặt nào để đo"
          next
        end
        org, xa, ya, za, hn, gc = khung(chu, world, m[:n0])
        hc = hn * 0.3
        org2 = doi(org, ya, -((hn * 0.2 + hc) / 0.0254))
        ghi_chu_3d(gr, "#{fmt_dot(m[:area])} m2#{day_txt(m)}", org2, xa, ya, za, hc)
        rows << [name, m[:pos], m[:neg], m[:area], m[:bo], m[:day], m[:deu], nguon, inst, world, gc, m[:roi], m[:nkhoi]]
      end
      model.commit_operation
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
      return
    end
    walls.each_with_index { |w, i| loi << "#{w[2]}: HÌNH BỊ ĐỔI" if full_sig(w[0]) != truoc[i] }

    out = ["Tên\tMặt 1 (m2)\tMặt 2 (m2)\tLấy (m2)\tDày (mm)\tMặt cạnh/mỏng BỎ QUA (m2)\tKhối rời BỎ QUA (m2)\tNguồn tên\tKhung chữ\tKiểm riêng"]
    gop = {}
    rows.each do |n, a, b, c, bo, day, deu, nguon, _inst, _w, gc, roi, nk|
      g = (gop[n] ||= { sl: 0, max: 0.0 })
      g[:sl] += 1
      g[:max] = [g[:max], c].max
      out << "#{n}\t#{fmt(a)}\t#{fmt(b)}\t#{fmt(c)}\t#{day ? (day * 1000).round.to_s + (deu ? '' : ' (không đều)') : 'không đo được'}\t#{fmt(bo)}\t#{fmt(roi)}\t#{nguon}\t#{gc}\t#{(nk > 1 ? "GỒM #{nk} KHỐI RỜI: chỉ lấy khối lớn nhất; " : '') + ((day.nil? || day < 0.05 || day > 0.35 || !deu) ? 'LẠ: độ dày bất thường, kiểm lại' : '')}"
    end
    out << ''
    out << 'Tổng theo chữ cái (mỗi tên 1 lần, lấy bản lớn nhất)'
    gop.keys.reject { |n| n.start_with?('?') }.group_by { |n| n[0] }.sort.each do |ch, ns|
      out << "Tường #{ch}\t#{fmt(ns.inject(0.0) { |s, n| s + gop[n][:max] })}"
    end
    out << ''
    out << "Đã duyệt #{st[:seen]} group/component, nhận #{walls.size} tấm tường trong suốt có chữ tên (bỏ: #{st[:thieu_chu]} tấm trong suốt thiếu chữ tên, #{st[:dac]} tấm không trong suốt, #{st[:khong_do]} tấm không đo được hoặc < 0,3 m2)."
    unless rows.select { |r| r[0].start_with?('?') }.empty?
      out << 'Tường chưa đọc được tên (chữ 3D). Bảng đối chiếu: tên | group | definition | tâm x,y,z (m)'
      rows.select { |r| r[0].start_with?('?') }.each do |r|
        inst = r[8]
        c = r[9] * inst.definition.bounds.center
        out << "#{r[0]}\t#{inst.name.inspect}\t#{inst.is_a?(Sketchup::ComponentInstance) ? inst.definition.name.inspect : '-'}\t#{[c.x, c.y, c.z].map { |v| format('%.1f', v * 0.0254) }.join(', ')}"
      end
    end
    out.concat(loi.map { |l| "CẢNH BÁO: #{l}" })

    dir = File.join(Dir.home, 'Documents')
    dir = Dir.tmpdir unless File.directory?(dir)
    path = File.join(dir, "DienTichTuong_#{Time.now.strftime('%Y%m%d_%H%M%S')}.txt")
    begin
      File.open(path, 'w:UTF-8') { |f| f.write("\uFEFF" + out.join("\r\n")) }
    rescue StandardError => ex
      path = "(không ghi được file: #{ex.message})"
    end
    puts out.join("\n")
    begin
      if Sketchup.platform == :platform_win
        IO.popen('clip', 'wb') { |io| io.write("\uFEFF".encode('UTF-16LE') + out.join("\r\n").encode('UTF-16LE')) }
      end
    rescue StandardError
      nil
    end
    hinh = loi.any? { |l| l.include?('HÌNH BỊ ĐỔI') } ? 'CÓ CẢNH BÁO HÌNH ĐỔI, xem Ruby Console' : 'Tường KHÔNG đổi (so trước/sau: số mặt, cạnh, diện tích, vị trí, hộp bao)'
    UI.messagebox("Đã ghi chữ 3D diện tích cho #{rows.size} tấm (#{gop.size} tên).\n#{hinh}\nBảng đã chép vào clipboard và lưu ở:\n#{path}#{loi.empty? ? '' : "\n\nCảnh báo: #{loi.size} (xem Ruby Console)"}")
  end
end

PhucDienTichTuong.dat_ten
