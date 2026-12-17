# encoding: UTF-8
# Chép từ "Phuc Tools – Mái gập UIA" v4.1 (15/11/2026, Phúc + Claude), bỏ menu/thanh công cụ riêng.
# Giữ DICT 'PhucTools' và tag _BACKUP_goc để mô hình Yongding cũ vẫn dùng được. NGUYÊN TẮC: không xoá đồ gốc.
require 'sketchup.rb'

module PhucBoTool
module PavilionYongding
module Mai
  VERSION_NO = '4.1' unless defined?(VERSION_NO)
  VERSION_DATE = '15/11/2026' unless defined?(VERSION_DATE)
  BACKUP_TAG = '_BACKUP_goc'.freeze unless defined?(BACKUP_TAG)
  DICT       = 'PhucTools'.freeze unless defined?(DICT)
  NO_MAT     = '(không đổi)'.freeze unless defined?(NO_MAT)
  BEAM_MODES = 'Một bên – trái|Một bên – phải|Hai bên'.freeze unless defined?(BEAM_MODES)

  # ---------------- tiện ích chung ----------------
  def self.model; Sketchup.active_model; end

  def self.backup_layer
    l = model.layers[BACKUP_TAG] || model.layers.add(BACKUP_TAG)
    l.visible = false
    l
  end

  # ẩn đồ gốc vào tag backup – không xóa
  def self.backup!(ent)
    ent.layer = backup_layer
  end

  def self.solid_like?(e)
    e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
  end

  # mọi đỉnh của group/component (đệ quy), toạ độ của ngữ cảnh cha
  def self.points_of(ent)
    pts = []
    walk = lambda do |ents, tr|
      ents.each do |x|
        if x.is_a?(Sketchup::Edge)
          x.vertices.each { |v| pts << v.position.transform(tr) }
        elsif solid_like?(x)
          walk.call(x.definition.entities, tr * x.transformation)
        end
      end
    end
    walk.call(ent.definition.entities, ent.transformation)
    pts
  end

  # hướng ngang chính (PCA trên mặt XY)
  def self.main_dir(pts)
    n  = pts.size.to_f
    mx = pts.inject(0.0) { |s, p| s + p.x } / n
    my = pts.inject(0.0) { |s, p| s + p.y } / n
    sxx = sxy = syy = 0.0
    pts.each { |p| dx = p.x - mx; dy = p.y - my; sxx += dx * dx; sxy += dx * dy; syy += dy * dy }
    ang = 0.5 * Math.atan2(2 * sxy, sxx - syy)
    Geom::Vector3d.new(Math.cos(ang), Math.sin(ang), 0)
  end

  def self.dot2(p, v); p.x * v.x + p.y * v.y; end

  def self.median(a)
    s = a.sort; m = s.size / 2
    s.size.odd? ? s[m] : (s[m - 1] + s[m]) / 2.0
  end

  def self.mm(v);  v.to_f.mm; end
  def self.to_mm(len); (len.to_f * 25.4).round(1); end

  def self.material_names
    [NO_MAT] + model.materials.map(&:display_name).sort
  end

  def self.find_mat(name)
    return nil if name.nil? || name == NO_MAT
    model.materials.find { |m| m.display_name == name || m.name == name }
  end

  # vật liệu dùng nhiều nhất (theo diện tích) trong các đối tượng
  def self.dominant_material(ents)
    score = Hash.new(0.0)
    walk = lambda do |list, inherited|
      list.each do |x|
        if x.is_a?(Sketchup::Face)
          m = x.material || inherited
          score[m.display_name] += x.area if m
        elsif solid_like?(x)
          walk.call(x.definition.entities, x.material || inherited)
        end
      end
    end
    ents.each { |e| walk.call(e.definition.entities, e.material) }
    score.max_by { |_, v| v }&.first
  end

  def self.paint!(group, mat)
    return unless mat
    group.material = mat
    group.entities.grep(Sketchup::Face).each { |f| f.material = mat }
  end

  # hộp theo hệ trục (o, d, b, n): s dọc dốc, w ngang, h pháp tuyến
  def self.box(ents, o, d, b, n, s0, s1, w0, w1, h0, h1)
    pt = lambda { |s, w, h| o.offset(d, s).offset(b, w).offset(n, h) }
    f = ents.add_face(pt[s0, w0, h1], pt[s1, w0, h1], pt[s1, w1, h1], pt[s0, w1, h1])
    f.reverse! if f.normal.dot(n) < 0
    f.pushpull(-(h1 - h0))
  end

  # =====================================================================
  # [1] DỰNG LẠI MÁI
  # =====================================================================
  PANEL_DEF = { 'beam_w' => 80, 'beam_h' => 150, 'slab_t' => 20,
                'overhang' => 1040, 'gap' => 0 }.freeze unless defined?(PANEL_DEF)

  def self.panel_params
    h = {}
    PANEL_DEF.each { |k, v| h[k] = model.get_attribute(DICT, k, v).to_f }
    h['mat_slab'] = model.get_attribute(DICT, 'mat_slab', NO_MAT)
    h['mat_beam'] = model.get_attribute(DICT, 'mat_beam', NO_MAT)
    h['beam_mode'] = model.get_attribute(DICT, 'beam_mode', BEAM_MODES.split('|').first)
    h
  end

  def self.ask_panel_params(defaults)
    names = material_names
    prompts = ['Dầm – bề ngang (mm)', 'Dầm – chiều cao, tính từ đáy tấm xuống (mm)',
               'Tấm mái – độ dày (mm)', 'Đuôi dầm vươn quá mép tấm (mm)',
               'Khe hở giữa 2 tấm cạnh nhau (mm)', 'Vật liệu tấm mái', 'Vật liệu dầm',
               'Dầm mỗi tấm (khép sát thì chọn Một bên)']
    vals = [defaults['beam_w'], defaults['beam_h'], defaults['slab_t'], defaults['overhang'],
            defaults['gap'], defaults['mat_slab'], defaults['mat_beam'], defaults['beam_mode']]
    vals = vals.map { |v| v.is_a?(Float) ? v.round(1).to_s : v.to_s }
    lists = ['', '', '', '', '', names.join('|'), names.join('|'), BEAM_MODES]
    r = UI.inputbox(prompts, vals, lists, 'Phuc Tools – Thông số mái gập')
    return nil unless r
    { 'beam_w' => r[0].to_f, 'beam_h' => r[1].to_f, 'slab_t' => r[2].to_f,
      'overhang' => r[3].to_f, 'gap' => r[4].to_f, 'mat_slab' => r[5], 'mat_beam' => r[6],
      'beam_mode' => r[7] }
  end

  def self.save_panel_params(p)
    p.each { |k, v| model.set_attribute(DICT, k, v) }
  end

  # Đo 1 tấm cũ -> khung toạ độ (lưu lại để dựng / cập nhật)
  def self.measure_panel(g, a)
    pts = points_of(g)
    b   = Geom::Vector3d.new(-a.y, a.x, 0)
    us  = pts.map { |p| dot2(p, a) }
    ws  = pts.map { |p| dot2(p, b) }
    umin, umax = us.minmax
    wmin, wmax = ws.minmax
    tol = 40.mm
    zlh = pts.each_index.select { |i| us[i] < umin + tol }.map { |i| pts[i].z }.min
    zlt = pts.each_index.select { |i| us[i] > umax - tol }.map { |i| pts[i].z }.min
    slope = (zlh - zlt) / (umax - umin)
    top = pts.max_by(&:z)
    { 'top' => [top.x, top.y, top.z].map(&:to_f), 'a' => [a.x, a.y].map(&:to_f),
      'slope' => slope.to_f, 'wc' => ((wmin + wmax) / 2.0).to_f,
      'width' => (wmax - wmin).to_f, 'tail' => umax.to_f }
  end

  # Dựng 1 bộ mái (tấm + 2 dầm) từ khung đo + thông số chung
  def self.build_panel(ents, f, p, width, target_tail, idx)
    a  = Geom::Vector3d.new(f['a'][0], f['a'][1], 0)
    b  = Geom::Vector3d.new(-a.y, a.x, 0)
    s  = f['slope']
    d  = Geom::Vector3d.new(a.x, a.y, -s).normalize
    n  = Geom::Vector3d.new(s * a.x, s * a.y, 1).normalize
    top = Geom::Point3d.new(*f['top'])
    # gốc: mép trên đầu tấm, nằm trên trục giữa tấm
    shift = f['wc'] - dot2(top, b)
    o  = top.offset(b, shift)
    t  = mm(p['slab_t']); bh = mm(p['beam_h']); bw = mm(p['beam_w'])
    na = n.x * a.x + n.y * a.y
    da = d.x * a.x + d.y * a.y
    # đường đuôi chuẩn đo ở mép dưới dầm cũ (dầm cũ cao 80) -> quy về đỉnh dầm
    u_target = target_tail - 80.mm * na
    lb = (u_target - dot2(o, a) + t * na) / da          # dài dầm theo dốc
    ls = lb - mm(p['overhang'])                         # dài tấm theo dốc
    hw = width / 2.0

    parent = ents.add_group
    parent.name = format('Mai gap %02d', idx)
    slab = parent.entities.add_group
    slab.name = format('Tam mai %02d', idx)
    box(slab.entities, o, d, b, n, 0, ls, -hw, hw, -t, 0)
    paint!(slab, find_mat(p['mat_slab']))
    sides = [[-hw, -hw + bw, 'trai'], [hw - bw, hw, 'phai']]
    mode  = p['beam_mode'].to_s
    sides = [sides[0]] if mode.include?('trái')     # 1 dầm/tấm -> mỗi chỗ nối đúng 1 thanh
    sides = [sides[1]] if mode.include?('phải')
    sides.each do |w0, w1, side|
      bm = parent.entities.add_group
      bm.name = format('Dam %s %02d', side, idx)
      box(bm.entities, o, d, b, n, 0, lb, w0, w1, -t - bh, -t)
      paint!(bm, find_mat(p['mat_beam']))
    end
    parent.set_attribute(DICT, 'generated', 'panel')
    f.each { |k, v| parent.set_attribute(DICT, 'f_' + k, v) }
    parent.set_attribute(DICT, 'width', width.to_f)
    parent.set_attribute(DICT, 'target', target_tail.to_f)
    parent.set_attribute(DICT, 'idx', idx)
    parent
  end

  def self.rebuild_panels
    sel = model.selection.select { |e| solid_like?(e) && e.get_attribute(DICT, 'generated').nil? }
    if sel.size < 1
      UI.messagebox("Hãy chọn các group TẤM MÁI cũ (tấm + dầm đang dính chung) rồi bấm lại.\n" \
                    'Mẹo: vào trong group cha, chọn cả hàng tấm (kể cả tấm đã làm xong để lấy chuẩn).')
      return
    end
    # hướng dốc chung: lấy theo tấm dài nhất, đầu cao -> đuôi thấp
    ref  = sel.max_by { |e| e.bounds.diagonal }
    rpts = points_of(ref)
    a    = main_dir(rpts)
    hi   = rpts.max_by(&:z)
    mid  = rpts.inject(0.0) { |s2, p| s2 + dot2(p, a) } / rpts.size
    a.reverse! if dot2(hi, a) > mid

    frames = sel.map { |e| measure_panel(e, a) }
    tails  = frames.map { |f| f['tail'] }
    near   = tails.select { |u| u > tails.max - 100.mm }
    target = median(near)                                # đường đuôi chuẩn

    defaults = panel_params
    if defaults['mat_slab'] == NO_MAT
      dm = dominant_material(sel)
      defaults['mat_slab'] = dm || NO_MAT
      defaults['mat_beam'] = dm || NO_MAT
    end
    p = ask_panel_params(defaults)
    return unless p

    # bước tấm (pitch) = khoảng cách tâm 2 tấm liền kề
    wcs = frames.map { |f| f['wc'] }.sort
    gaps = wcs.each_cons(2).map { |x, y| y - x }.select { |g| g > 200.mm }
    pitch = gaps.empty? ? nil : median(gaps)

    model.start_operation('Phuc – Dựng lại mái', true)
    begin
      ents = sel.first.parent.entities
      sel.zip(frames).sort_by { |_, f| f['wc'] }.each_with_index do |(e, f), i|
        width = pitch ? pitch - mm(p['gap']) : f['width']
        build_panel(ents, f, p, width, target, i + 1)
        backup!(e)
      end
      save_panel_params(p)
      model.set_attribute(DICT, 'pitch', pitch.to_f) if pitch
      model.commit_operation
    rescue => ex
      model.abort_operation
      UI.messagebox("Lỗi: #{ex.message}\n#{ex.backtrace.first(3).join("\n")}")
      return
    end
    UI.messagebox("Xong #{sel.size} tấm.\nĐuôi chuẩn: kéo tới cùng 1 đường.\n" \
                  "Bước tấm: #{pitch ? to_mm(pitch) : '—'} mm, khe: #{p['gap']} mm.\n" \
                  "Đồ gốc đã ẩn vào tag #{BACKUP_TAG} (không xóa).")
  end

  # [1b] cập nhật toàn bộ mái do plugin tạo – đổi thông số 1 lần ra hàng loạt
  def self.update_panels
    ents = model.active_entities
    gens = ents.select { |e| e.is_a?(Sketchup::Group) && e.get_attribute(DICT, 'generated') == 'panel' }
    if gens.empty?
      UI.messagebox("Không thấy mái do plugin tạo trong ngữ cảnh đang mở.\n" \
                    'Hãy mở (double-click) vào đúng group chứa các "Mai gap xx".')
      return
    end
    p = ask_panel_params(panel_params)
    return unless p
    pitch = model.get_attribute(DICT, 'pitch', nil)
    model.start_operation('Phuc – Cập nhật mái', true)
    begin
      gens.each do |g|
        f = {}
        %w[top a slope wc width tail].each { |k| f[k] = g.get_attribute(DICT, 'f_' + k) }
        width  = pitch ? pitch - mm(p['gap']) : f['width']
        target = g.get_attribute(DICT, 'target')
        idx    = g.get_attribute(DICT, 'idx')
        build_panel(ents, f, p, width, target, idx)
        g.erase!   # chỉ xoá group DO PLUGIN TẠO (không phải đồ gốc)
      end
      save_panel_params(p)
      model.commit_operation
    rescue => ex
      model.abort_operation
      UI.messagebox("Lỗi: #{ex.message}")
    end
  end

  # =====================================================================
  # [2] SÓNG LÊN / XUỐNG
  # =====================================================================
  def self.wave
    sel = model.selection.select { |e| solid_like?(e) }
    if sel.size < 2
      UI.messagebox('Chọn các group/component cần lên xuống (từ cột đầu đến cột cuối) rồi bấm lại.')
      return
    end
    prompts = ['Biên độ lên/xuống (mm)', 'Số nhịp sóng trên cả đoạn',
               'Lệch pha (độ, 0 = đầu trái cao)', 'Dời cả loạt lên (+) / xuống (-) (mm)',
               'Đảo đầu bắt đầu']
    d = [model.get_attribute(DICT, 'w_amp', 300).to_s, model.get_attribute(DICT, 'w_k', 1.5).to_s,
         model.get_attribute(DICT, 'w_ph', 0).to_s, model.get_attribute(DICT, 'w_off', 0).to_s,
         model.get_attribute(DICT, 'w_rev', 'Không')]
    r = UI.inputbox(prompts, d, ['', '', '', '', 'Không|Có'], 'Phuc Tools – Sóng')
    return unless r
    amp, k, ph, off = r[0].to_f, r[1].to_f, r[2].to_f, r[3].to_f
    rev = r[4] == 'Có'

    model.start_operation('Phuc – Sóng', true)
    # lưu vị trí gốc lần đầu -> chạy lại không bị cộng dồn
    sel.each do |e|
      next if e.get_attribute(DICT, 'orig_tr')
      e.set_attribute(DICT, 'orig_tr', e.transformation.to_a)
    end
    ctr = sel.map do |e|
      Geom::Transformation.new(e.get_attribute(DICT, 'orig_tr')).origin
    end
    dir = main_dir(ctr)
    us  = ctr.map { |c| dot2(c, dir) }
    umin, umax = us.minmax
    span = [umax - umin, 1.mm].max
    sel.each_with_index do |e, i|
      t  = (us[i] - umin) / span
      t  = 1 - t if rev
      dz = mm(amp) * Math.cos(2 * Math::PI * k * t + ph * Math::PI / 180) + mm(off)
      orig = Geom::Transformation.new(e.get_attribute(DICT, 'orig_tr'))
      e.transformation = Geom::Transformation.translation([0, 0, dz]) * orig
    end
    { 'w_amp' => amp, 'w_k' => k, 'w_ph' => ph, 'w_off' => off, 'w_rev' => r[4] }
      .each { |kk, v| model.set_attribute(DICT, kk, v) }
    model.commit_operation
  end

  def self.wave_reset
    sel = model.selection.select { |e| solid_like?(e) && e.get_attribute(DICT, 'orig_tr') }
    return UI.messagebox('Chọn các đối tượng đã chạy Sóng để trả về vị trí gốc.') if sel.empty?
    model.start_operation('Phuc – Trả sóng về gốc', true)
    sel.each { |e| e.transformation = Geom::Transformation.new(e.get_attribute(DICT, 'orig_tr')) }
    model.commit_operation
  end

  # =====================================================================
  # [3] CẮT THANH NHÔ X mm SO VỚI MẶT TƯỜNG
  # =====================================================================
  class CutTool
    def initialize(mode = :bar); @mode = mode; end

    def activate
      @ip = Sketchup::InputPoint.new
      Sketchup.status_text = 'Đứng ở PHÍA thanh nhô ra, click lên MẶT PHẲNG chuẩn (tường / mép sàn).'
    end

    def onMouseMove(_f, x, y, view)
      @ip.pick(view, x, y)
      view.tooltip = @ip.face ? 'Mặt tường' : ''
      view.invalidate
    end

    def draw(view)
      @ip.draw(view) if @ip.valid?
    end

    def onLButtonDown(_f, x, y, view)
      @ip.pick(view, x, y)
      face = @ip.face
      unless face
        UI.messagebox('Chưa trúng mặt nào. Click lại lên mặt tường.')
        return
      end
      normal = face.normal.transform(@ip.transformation).normalize
      # phía nhô ra = phía camera đang nhìn (người dùng click mặt tường từ phía ngoài)
      normal.reverse! if (view.camera.eye - @ip.position).dot(normal) < 0
      Mai.cut_bars(@ip.position, normal, @mode)
      Sketchup.active_model.select_tool(nil)
    end
  end

  def self.cut_tool
    if model.selection.none? { |e| solid_like?(e) } && model.active_path.nil?
      UI.messagebox("Cách 1: chọn các thanh (group/component) rồi bấm nút 3.\n" \
                    "Cách 2: double-click MỞ VÀO TRONG component thanh, rồi bấm nút 3\n" \
                    '(sửa 1 lần, mọi bản sao ăn theo). Sau đó click lên MẶT PHẲNG chuẩn (tường/mép sàn).')
      return
    end
    model.select_tool(CutTool.new)
  end

  # hướng chính 3D (power iteration trên ma trận hiệp phương sai)
  def self.axis3(pts)
    n = pts.size.to_f
    c = [0, 1, 2].map { |k| pts.inject(0.0) { |s2, p| s2 + p[k] } / n }
    m = Array.new(3) { Array.new(3, 0.0) }
    pts.each do |p|
      d = [p.x - c[0], p.y - c[1], p.z - c[2]]
      3.times { |i| 3.times { |j| m[i][j] += d[i] * d[j] } }
    end
    v = [1.0, 0.7, 0.3]
    30.times do
      w = [0, 1, 2].map { |i| m[i][0] * v[0] + m[i][1] * v[1] + m[i][2] * v[2] }
      l = Math.sqrt(w.inject(0.0) { |s2, x| s2 + x * x }); break if l.zero?
      v = w.map { |x| x / l }
    end
    Geom::Vector3d.new(*v)
  end

  # 1 thanh = 1 cụm cạnh liền nhau; đưa ĐẦU thanh phía mặt phẳng tới đúng (mặt phẳng + keep)
  def self.fit_bar(ents, edges, tr, p0, nrm, keep, auto = false, max_move = 1000.mm, stat = nil)
    verts = edges.flat_map(&:vertices).uniq
    return 0 if verts.size < 4
    wp   = verts.map { |v| v.position.transform(tr) }
    # CHẶN 1: chỉ xử lý cụm có dạng THANH (dài >= 3 lần bề ngang, ngang <= 400)
    ax0 = axis3(wp)
    cx = wp.inject(0.0) { |a, p| a + p.x } / wp.size
    cy = wp.inject(0.0) { |a, p| a + p.y } / wp.size
    cz = wp.inject(0.0) { |a, p| a + p.z } / wp.size
    c0 = Geom::Point3d.new(cx, cy, cz)
    along = wp.map { |p| (p - c0).dot(ax0) }
    cross = wp.map { |p| d = p - c0; t = d.dot(ax0); Math.sqrt([d.length**2 - t * t, 0].max) }
    len = along.max - along.min
    wid = 2 * cross.max
    if wid > 400.mm || len < 3 * wid
      stat[:skip_shape] += 1 if stat
      return 0
    end
    if auto      # phía lòi ra = phía NGƯỢC với thân thanh (thân nằm bên nào thì lòi sang bên kia)
      cen = wp.inject(0.0) { |s2, p| s2 + (p - p0).dot(nrm) } / wp.size
      nrm = cen > 0 ? nrm.reverse : nrm
    end
    ax   = axis3(wp)
    ad   = ax.dot(nrm)
    # CHẶN 2: thanh phải gần VUÔNG GÓC với mặt phẳng (lệch <= 25°)
    if ad.abs < 0.9
      stat[:skip_angle] += 1 if stat
      return 0
    end
    ts   = wp.map { |p| p.x * ax.x + p.y * ax.y + p.z * ax.z }
    ds   = wp.map { |p| (p - p0).dot(nrm) }
    return 0 if ds.min > keep                      # cả thanh nằm ngoài -> bỏ
    t_end = ad > 0 ? ts.max : ts.min              # đầu thanh hướng ra phía mặt phẳng
    inv = tr.inverse
    mv = []; vec = []
    verts.each_with_index do |v, i|
      next unless (ts[i] - t_end).abs < 2.mm || ds[i] > keep + 0.1.mm
      dt = (keep - ds[i]) / ad
      # CHẶN 3: không dời quá giới hạn -> bỏ cả thanh (tránh kéo vô tận)
      if dt.abs > max_move
        stat[:skip_far] += 1 if stat
        return 0
      end
      next if dt.abs < 0.1.mm
      mv << v
      vec << Geom::Vector3d.new(ax.x * dt, ax.y * dt, ax.z * dt).transform(inv)
    end
    ents.transform_by_vectors(mv, vec) unless mv.empty?
    mv.empty? ? 0 : 1
  end

  def self.edge_clusters(ents)
    seen = {}; out = []
    ents.grep(Sketchup::Edge).each do |e|
      next if seen[e]
      grp = e.all_connected.grep(Sketchup::Edge)
      grp.each { |x| seen[x] = true }
      out << grp
    end
    out
  end

  def self.cut_bars(p0, nrm, mode = :bar)
    names = material_names
    key  = mode == :col ? 'col_len' : 'cut_len'
    dirs = 'Tự động (lòi về phía ngược thân thanh)|Phía tôi đang nhìn|Ngược phía tôi nhìn'
    title = mode == :col ? 'Kéo cột lòi qua mặt phẳng' : 'Kéo / cắt thanh tới mặt phẳng'
    r = UI.inputbox(['Lòi qua mặt phẳng đã click (mm)  (0 = vừa chạm)', 'Vật liệu gán cho thanh',
                     'Phía lòi ra', 'Dời tối đa mỗi thanh (mm) – quá thì bỏ qua'],
                    [model.get_attribute(DICT, key, mode == :col ? 150 : 243).to_s, NO_MAT, dirs.split('|').first,
                     model.get_attribute(DICT, 'max_move', 1000).to_s],
                    ['', names.join('|'), dirs, ''], "Phuc Tools v#{VERSION_NO} – #{title}")
    return unless r
    keep = mm(r[0]); mat = find_mat(r[1]); max_move = mm(r[3])
    model.set_attribute(DICT, 'max_move', r[3].to_f)
    stat = { skip_shape: 0, skip_angle: 0, skip_far: 0 }
    auto = r[2].start_with?('Tự')
    nrm.reverse! if r[2].start_with?('Ngược')
    model.start_operation('Phuc – Kéo/cắt thanh', true)
    done = 0
    bars = model.selection.select { |e| solid_like?(e) }
    jobs = []
    if bars.empty?                                   # đang mở trong component
      jobs << [model.active_entities, model.edit_transform, nil]
    else
      base = model.edit_transform
      bars.each do |e|
        copy = e.parent.entities.add_instance(e.definition, e.transformation)
        copy.name = e.name.to_s + ' (goc)'
        backup!(copy)                                # bản gốc ẩn, không xoá
        e.make_unique
        jobs << [e.definition.entities, base * e.transformation, e]
      end
    end
    # gom cả group/component lồng bên trong (cột hay nằm sâu 1-2 cấp)
    all = []
    expand = lambda do |ents, tr, e|
      all << [ents, tr, e]
      ents.select { |x| solid_like?(x) }.each do |c|
        c.make_unique
        expand.call(c.definition.entities, tr * c.transformation, nil)
      end
    end
    jobs.each { |j| expand.call(*j) }
    all.each do |ents, tr, _e|
      edge_clusters(ents).each { |grp| done += fit_bar(ents, grp, tr, p0, nrm, keep, auto, max_move, stat) }
    end
    jobs.each do |ents, tr, e|
      if mat
        e ? paint_deep!(e, mat) : ents.grep(Sketchup::Face).each { |f| f.material = mat }
      end
    end
    model.set_attribute(DICT, key, r[0].to_f)
    model.commit_operation
    note = bars.empty? ? 'Sửa trong component -> mọi bản sao ăn theo. Ctrl+Z để hoàn tác.' : "Bản gốc ẩn trong tag #{BACKUP_TAG}."
    UI.messagebox("Đã chỉnh #{done} thanh: đầu thanh lòi #{r[0]} mm qua mặt phẳng.\n" \
                  "Bỏ qua: #{stat[:skip_shape]} cụm không phải dạng thanh, #{stat[:skip_angle]} thanh không vuông góc mặt phẳng, " \
                  "#{stat[:skip_far]} thanh phải dời quá #{r[3]} mm.\n" + note)
  end

  # =====================================================================
  # [4] CHỈNH KHE: nới rộng / thu hẹp đều 2 bên, giữ tâm + giữ bề ngang dầm
  #     (nửa trái dời sang phải, nửa phải dời sang trái -> dầm biên giữ 80)
  # =====================================================================
  def self.make_gap
    sel = model.selection.select { |e| solid_like?(e) }
    if sel.size < 2
      UI.messagebox("Chọn ít nhất 2 tấm mái nằm cạnh nhau (chọn cả hàng càng tốt) rồi bấm lại.\n" \
                    'Plugin tự đo bước giữa các tấm để tính bề rộng.')
      return
    end
    ref = sel.max_by { |e| e.bounds.diagonal }
    a   = main_dir(points_of(ref))                       # hướng dọc tấm
    b   = Geom::Vector3d.new(-a.y, a.x, 0)               # hướng ngang hàng
    info = sel.map do |e|
      ws = points_of(e).map { |p| dot2(p, b) }
      wmin, wmax = ws.minmax
      [e, (wmin + wmax) / 2.0, wmax - wmin]
    end
    wcs   = info.map { |x| x[1] }.sort
    steps = wcs.each_cons(2).map { |x, y| y - x }.select { |s| s > 200.mm }
    pitch = steps.empty? ? nil : median(steps)
    r = UI.inputbox(['Khe hở giữa 2 tấm (mm)', 'Bước tấm đo được (mm) – sửa nếu sai'],
                    [model.get_attribute(DICT, 'gap2', 0).to_s, pitch ? to_mm(pitch).to_s : '1200'],
                    'Phuc Tools – Chỉnh khe (0 = đóng kín)')
    return unless r
    gap = mm(r[0]); pitch = mm(r[1])
    target = pitch - gap

    model.start_operation('Phuc – Tạo khe', true)
    fixed = 0; skipped = 0
    pp = panel_params
    info.each do |e, wc, width|
      delta = width - target          # > 0: thu hẹp ; < 0: nới rộng (đóng khe)
      if delta.abs < 1.mm
        skipped += 1
        next
      end
      # tấm do nút 1 tạo -> dựng lại đúng bề rộng mới (giữ tâm, dầm giữ nguyên)
      if e.get_attribute(DICT, 'generated') == 'panel'
        f = {}
        %w[top a slope wc width tail].each { |k| f[k] = e.get_attribute(DICT, 'f_' + k) }
        build_panel(e.parent.entities, f, pp, target, e.get_attribute(DICT, 'target'),
                    e.get_attribute(DICT, 'idx'))
        e.erase!                      # chỉ group DO PLUGIN TẠO; bản gốc vẫn ở tag backup
        fixed += 1
        next
      end
      copy = e.parent.entities.add_instance(e.definition, e.transformation)
      copy.name = e.name.to_s + ' (goc)'
      backup!(copy)                                     # bản gốc ẩn, không xoá
      e.make_unique
      tr = e.transformation; inv = tr.inverse
      half = delta / 2.0
      ents = e.definition.entities
      verts = ents.grep(Sketchup::Edge).flat_map(&:vertices).uniq
      vecs = verts.map do |v|
        w = dot2(v.position.transform(tr), b)
        s = w > wc ? -half : half
        Geom::Vector3d.new(b.x * s, b.y * s, 0).transform(inv)
      end
      ents.transform_by_vectors(verts, vecs) unless verts.empty?
      # group con lồng bên trong (nếu có): dời nguyên khối theo phía của nó
      ents.select { |x| solid_like?(x) }.each do |x|
        c = x.bounds.center.transform(tr)
        s = dot2(c, b) > wc ? -half : half
        x.transform!(Geom::Transformation.translation(Geom::Vector3d.new(b.x * s, b.y * s, 0).transform(inv)))
      end
      fixed += 1
    end
    model.set_attribute(DICT, 'gap2', r[0].to_f)
    model.commit_operation
    UI.messagebox("Đã chỉnh #{fixed} tấm (bỏ qua #{skipped} tấm đã đúng bề rộng).\n" \
                  "Bề rộng mới: #{to_mm(target)} mm, khe #{r[0]} mm.\nBản gốc ẩn trong tag #{BACKUP_TAG}.")
  end

  # =====================================================================
  # [5] HÚT VẬT LIỆU: click mặt mẫu (file gốc) -> áp cho các đối tượng đang chọn
  # =====================================================================
  class MatchTool
    def activate
      @ip = Sketchup::InputPoint.new
      Sketchup.status_text = 'Click lên MẶT MẪU có vật liệu đúng (của file gốc).'
    end

    def onMouseMove(_f, x, y, view)
      @ip.pick(view, x, y)
      m = Mai.material_at(@ip)
      view.tooltip = m ? "Vật liệu: #{m.display_name}" : 'Không có vật liệu'
      view.invalidate
    end

    def draw(view)
      @ip.draw(view) if @ip.valid?
    end

    def onLButtonDown(_f, x, y, view)
      @ip.pick(view, x, y)
      m = Mai.material_at(@ip)
      unless m
        UI.messagebox('Chỗ này không có vật liệu. Click lại lên mặt có vật liệu mẫu.')
        return
      end
      Mai.apply_match(m)
      Sketchup.active_model.select_tool(nil)
    end
  end

  # vật liệu thật đang hiển thị tại điểm click (mặt -> mặt sau -> group cha gần nhất)
  def self.material_at(ip)
    f = ip.face
    return nil unless f
    m = f.material || f.back_material
    return m if m
    path = ip.instance_path.to_a rescue []
    path.reverse.each { |e| return e.material if solid_like?(e) && e.material }
    nil
  end

  def self.paint_deep!(ent, mat)
    ent.material = mat
    walk = lambda do |ents|
      ents.each do |x|
        if x.is_a?(Sketchup::Face) then x.material = mat
        elsif solid_like?(x) then x.material = mat; walk.call(x.definition.entities)
        end
      end
    end
    walk.call(ent.definition.entities)
  end

  def self.match_tool
    if model.selection.none? { |e| solid_like?(e) }
      UI.messagebox('Chọn các tấm/dầm cần đổi vật liệu trước, rồi bấm nút 5 và click lên mặt mẫu.')
      return
    end
    model.select_tool(MatchTool.new)
  end

  def self.apply_match(mat)
    targets = model.selection.select { |e| solid_like?(e) }
    opts = 'Cả tấm và dầm|Chỉ tấm mái|Chỉ dầm'
    r = UI.inputbox(["Áp vật liệu \"#{mat.display_name}\" cho"], [opts.split('|').first],
                    [opts], 'Phuc Tools – Hút vật liệu')
    return unless r
    do_slab = r[0] != 'Chỉ dầm'
    do_beam = r[0] != 'Chỉ tấm mái'
    model.start_operation('Phuc – Hút vật liệu', true)
    targets.each do |e|
      if e.get_attribute(DICT, 'generated') == 'panel'
        e.entities.each do |c|
          next unless c.is_a?(Sketchup::Group)
          paint!(c, mat) if (c.name =~ /^Tam mai/ && do_slab) || (c.name =~ /^Dam/ && do_beam)
        end
      else
        paint_deep!(e, mat)   # tấm gốc tấm+dầm dính chung -> áp toàn bộ
      end
    end
    model.set_attribute(DICT, 'mat_slab', mat.display_name) if do_slab
    model.set_attribute(DICT, 'mat_beam', mat.display_name) if do_beam
    model.commit_operation
    UI.messagebox("Đã áp \"#{mat.display_name}\" cho #{targets.size} đối tượng (#{r[0]}).\n" \
                  'Nút 1b về sau sẽ giữ vật liệu này.')
  end

  # =====================================================================
  # [6] KÉO CHÂN CỘT XUỐNG: cột đang kẹt ở dầm/sàn -> kéo xuống bằng cột mẫu
  #     Chỉ kéo các ĐẦU DƯỚI TỰ DO của cạnh đứng (không đụng dầm/sàn dính chung)
  # =====================================================================
  class FootTool
    def activate
      @ip = Sketchup::InputPoint.new
      Sketchup.status_text = 'Click vào MÉP DƯỚI của dầm/vùng biên (hoặc chân cột mẫu). Chân cột sẽ lòi ra thêm X mm dưới mép đó.'
    end

    def onMouseMove(_f, x, y, view)
      @ip.pick(view, x, y)
      view.tooltip = @ip.valid? ? "Cao độ: #{Mai.to_mm(@ip.position.z)} mm" : ''
      view.invalidate
    end

    def draw(view)
      @ip.draw(view) if @ip.valid?
    end

    def onLButtonDown(_f, x, y, view)
      @ip.pick(view, x, y)
      return unless @ip.valid?
      Mai.extend_feet(@ip.position.z)
      Sketchup.active_model.select_tool(nil)
    end
  end

  def self.foot_tool
    if model.selection.none? { |e| solid_like?(e) } && model.active_path.nil?
      UI.messagebox("Chọn các CỘT (group/component) – hoặc double-click mở vào trong component cột –\n" \
                    'rồi bấm nút 6 và click lên MẶT PHẲNG chuẩn (mặt sàn / mặt dưới dầm / mặt đất).')
      return
    end
    model.select_tool(CutTool.new(:col))
  end

  def self.foot_tool_old
    if model.selection.none? { |e| solid_like?(e) }
      UI.messagebox("Chọn các group/component chứa cột bị kẹt (cột chưa lòi xuống), rồi bấm nút 6\n" \
                    'và click vào CHÂN một cột mẫu đã lòi ra đúng.')
      return
    end
    model.select_tool(FootTool.new)
  end

  def self.vertical?(edge, tr)
    v = edge.line[1].transform(tr)
    v.length > 0 && v.normalize.z.abs > 0.999
  end

  # gom các đỉnh "đầu dưới tự do" cần kéo trong 1 entities (đệ quy, make_unique con)
  def self.feet_pass(ents, wtr, target, min_len, max_ext, stat, equal = false)
    inv = wtr.inverse
    cand = {}
    ents.grep(Sketchup::Edge).each do |e|
      next unless vertical?(e, wtr)
      a, b = e.vertices
      za = a.position.transform(wtr).z; zb = b.position.transform(wtr).z
      low, high = za < zb ? [a, b] : [b, a]
      next if (zb - za).abs < min_len
      zl = [za, zb].min; zh = [za, zb].max
      diff = zl - target
      next if diff.abs < 1.mm || diff.abs > max_ext
      next if diff < 0 && !equal                      # chỉ kéo xuống
      next if diff < 0 && zh <= target + 20.mm        # cắt bớt nhưng không lật cột
      cand[low] = zl
    end
    # loại đỉnh còn cạnh đứng đi xuống tiếp (cột xuyên dầm) hoặc dính hình khác
    ok = cand.keys.select do |v|
      v.edges.all? do |e|
        o = e.other_vertex(v)
        if vertical?(e, wtr)
          o.position.transform(wtr).z > v.position.transform(wtr).z   # chỉ đi lên
        else
          cand.key?(o)                                                # nối với đầu dưới khác
        end
      end
    end
    unless ok.empty?
      vecs = ok.map { |v| Geom::Vector3d.new(0, 0, -(cand[v] - target)).transform(inv) }
      ents.transform_by_vectors(ok, vecs)
      stat[:verts] += ok.size
    end
    ents.select { |x| solid_like?(x) }.each do |c|
      c.make_unique
      feet_pass(c.definition.entities, wtr * c.transformation, target, min_len, max_ext, stat, equal)
    end
  end

  def self.extend_feet(target_z)
    sel = model.selection.select { |e| solid_like?(e) }
    r = UI.inputbox(['Lòi ra thêm dưới mép đã click (mm)', 'Chỉ xét cạnh đứng dài hơn (mm)',
                     'Dời tối đa (mm) – tránh kéo nhầm vật khác',
                     'Cho bằng nhau (cột dài quá thì cắt bớt)'],
                    [model.get_attribute(DICT, 'foot_out', 150).to_s,
                     model.get_attribute(DICT, 'foot_min', 100).to_s,
                     model.get_attribute(DICT, 'foot_max', 800).to_s, 'Có'],
                    ['', '', '', 'Có|Không'], 'Phuc Tools – Kéo chân cột xuống')
    return unless r
    target  = target_z - mm(r[0])
    min_len = mm(r[1]); max_ext = mm(r[2]); equal = r[3] == 'Có'
    model.set_attribute(DICT, 'foot_out', r[0].to_f); model.set_attribute(DICT, 'foot_min', r[1].to_f)
    base = model.edit_transform
    model.start_operation('Phuc – Kéo chân cột', true)
    stat = { verts: 0 }
    sel.each do |e|
      copy = e.parent.entities.add_instance(e.definition, e.transformation)
      copy.name = e.name.to_s + ' (goc)'
      backup!(copy)                                   # bản gốc ẩn, không xoá
      e.make_unique
      feet_pass(e.definition.entities, base * e.transformation, target, min_len, max_ext, stat, equal)
    end
    model.set_attribute(DICT, 'foot_max', r[2].to_f)
    model.commit_operation
    UI.messagebox("Đã kéo #{stat[:verts]} đầu cạnh xuống cao độ #{to_mm(target)} mm " \
                  "(≈ #{stat[:verts] / 4} cột).\nBản gốc ẩn trong tag #{BACKUP_TAG}.")
  end

  # =====================================================================
  # [7] DỰNG DÂY CÁP: nét dây -> cáp thép có đường kính + chi tiết liên kết
  #     đầu trên: tai bản mã bắt vào gỗ + mắt nối chữ U (clevis) + chốt
  #     giữa: tăng đơ ; đầu dưới: mắt nối + (tuỳ chọn) bản đế tròn
  # =====================================================================
  def self.steel_mat
    model.materials['Thep khong gi'] || model.materials.add('Thep khong gi').tap { |m| m.color = Sketchup::Color.new(185, 188, 192) }
  end

  def self.perp(dir)
    ref = dir.parallel?(Z_AXIS) ? X_AXIS : Z_AXIS
    (dir * ref).normalize
  end

  # trụ tròn: tâm đáy c, hướng dir, bán kính r, dài len
  def self.cyl(ents, c, dir, r, len, segs = 16)
    g = ents.add_group
    e = g.entities.add_circle(c, dir, r, segs)
    f = g.entities.add_face(e)
    f.pushpull(f.normal.dot(dir) > 0 ? len : -len)
    g
  end

  # hộp chữ nhật tâm c, trục (u,v,w) kích thước (a,b,h) dọc w từ c
  def self.blk(ents, c, u, v, w, a, b, h)
    g = ents.add_group
    o = c.offset(u, -a / 2.0).offset(v, -b / 2.0)
    pts = [o, o.offset(u, a), o.offset(u, a).offset(v, b), o.offset(v, b)]
    f = g.entities.add_face(pts)
    f.pushpull(f.normal.dot(w) > 0 ? h : -h)
    g
  end

  # mắt nối chữ U + chốt tại điểm p, thân đi theo hướng dir (vào dây)
  def self.clevis(ents, p, dir, d)
    u = perp(dir); v = (dir * u).normalize
    parts = []
    parts << blk(ents, p, u, v, dir, 3 * d, 2.2 * d, 4 * d + 20.mm)         # thân mắt nối
    parts << cyl(ents, p.offset(v, -2 * d), v, 0.6 * d, 4 * d)               # chốt ngang
    parts << cyl(ents, p.offset(dir, 4 * d + 20.mm), dir, 0.75 * d, 3 * d)   # cổ ren
    parts
  end

  # dựng 1 sợi cáp từ 2 điểm (toạ độ của ents) – lưu thông số để nút 8 dựng lại được
  def self.build_cable(ents, a, b, opt, name)
    d = mm(opt['d'])
    lo, hi = a.z <= b.z ? [a, b] : [b, a]
    dir = hi - lo; len = dir.length; dir.normalize!
    cg = ents.add_group; cg.name = name
    ce = cg.entities
    fit = 4 * d + 20.mm + 3 * d                           # chiều dài 1 đầu nối
    if len < 2 * fit + 40.mm                              # DÂY NGẮN: thanh cáp + đai ốc 2 đầu, không mắt nối/tăng đơ
      nut = [[1.5 * d, 10.mm].max, len / 5].min
      cyl(ce, lo, dir, d / 2.0, len)
      cyl(ce, lo, dir, 0.9 * d, nut, 6) if opt['loop'] != 'lo'
      cyl(ce, hi.offset(dir.reverse, nut), dir, 0.9 * d, nut, 6) if opt['loop'] != 'hi'
      if opt['plate'] == 'Có'
        u = perp(dir)
        blk(ce, hi.offset(Z_AXIS, -(2 * d + 15.mm)), u, (dir * u).normalize, Z_AXIS, 8.mm, 6 * d + 40.mm, 4 * d + 60.mm) rescue nil
      end
      cyl(ce, lo.offset(Z_AXIS, -6.mm), Z_AXIS, [5 * d, 30.mm].max, 6.mm, 24) if opt['base'] == 'Có'
      paint_deep!(cg, steel_mat)
      cg.set_attribute(DICT, 'generated', 'cable')
      cg.set_attribute(DICT, 'lo', [lo.x, lo.y, lo.z].map(&:to_f))
      cg.set_attribute(DICT, 'hi', [hi.x, hi.y, hi.z].map(&:to_f))
      opt.each { |k, v| cg.set_attribute(DICT, 'c_' + k, v) }
      return cg
    end
    f_lo = opt['loop'] == 'lo' ? 0 : fit                  # đầu là khuyên móc vòng -> không có mắt nối
    f_hi = opt['loop'] == 'hi' ? 0 : fit
    clevis(ce, lo, dir, d) if f_lo > 0
    clevis(ce, hi, dir.reverse, d) if f_hi > 0
    core0 = lo.offset(dir, f_lo); core_len = len - f_lo - f_hi
    if opt['tb'] == 'Có' && core_len > 400.mm
      tb_len = [20 * d, 120.mm].max
      t0 = [len * opt['tbpos'].to_f / 100.0, f_lo + 50.mm].max
      t0 = [t0, len - f_hi - tb_len - 50.mm].min
      cyl(ce, core0, dir, d / 2.0, t0 - f_lo)                                     # cáp dưới
      cyl(ce, lo.offset(dir, t0), dir, 1.25 * d, tb_len, 12)                      # thân tăng đơ
      cyl(ce, lo.offset(dir, t0 + tb_len), dir, d / 2.0, len - f_hi - t0 - tb_len) # cáp trên
    elsif core_len > 0
      cyl(ce, core0, dir, d / 2.0, core_len)
    end
    if opt['plate'] == 'Có'                               # tai bản mã cắm lên gỗ
      u = perp(dir)
      blk(ce, hi.offset(Z_AXIS, -(2 * d + 15.mm)), u, (dir * u).normalize, Z_AXIS, 8.mm, 6 * d + 40.mm, 4 * d + 60.mm) rescue nil
    end
    cyl(ce, lo.offset(Z_AXIS, -6.mm), Z_AXIS, [5 * d, 30.mm].max, 6.mm, 24) if opt['base'] == 'Có'
    paint_deep!(cg, steel_mat)
    cg.set_attribute(DICT, 'generated', 'cable')
    cg.set_attribute(DICT, 'lo', [lo.x, lo.y, lo.z].map(&:to_f))
    cg.set_attribute(DICT, 'hi', [hi.x, hi.y, hi.z].map(&:to_f))
    opt.each { |k, v| cg.set_attribute(DICT, 'c_' + k, v) }
    cg
  end

  # =====================================================================
  # [8] VÒNG NỐI DÂY: kẹp ôm thanh ngang + tai + VÒNG THÉP (như nhẫn)
  #     các dây đang chọn được nối đầu vào vòng -> dây không trượt
  # =====================================================================
  def self.torus(ents, c, nrm, big_r, small_r, segs = 24)
    g = ents.add_group
    path = g.entities.add_circle(c, nrm, big_r, segs)
    u = (path.first.start.position - c).normalize
    tang = (nrm * u).normalize
    prof = g.entities.add_circle(c.offset(u, big_r), tang, small_r, 12)
    f = g.entities.add_face(prof)
    f.followme(path)
    g
  end

  # ống cong: quét tiết diện tròn r theo cung (tâm c, pháp tuyến n, trục x0, góc a0..a1)
  def self.bent_tube(ents, c, n, x0, rad, a0, a1, r)
    g = ents.add_group
    segs = [[((a1 - a0).abs / (Math::PI / 18)).ceil, 2].max, 24].min
    path = g.entities.add_arc(c, x0, n, rad, a0, a1, segs)
    p0 = path.first.start.position
    tan = path.first.line[1]
    prof = g.entities.add_circle(p0, tan, r, 12)
    f = g.entities.add_face(prof)
    f.followme(path)
    g
  end

  class RingTool
    def activate
      @ip = Sketchup::InputPoint.new
      Sketchup.status_text = 'Click lên THANH NGANG tại chỗ các dây gặp nhau.'
    end

    def onMouseMove(_f, x, y, view)
      @ip.pick(view, x, y); view.invalidate
    end

    def draw(view)
      @ip.draw(view) if @ip.valid?
    end

    def onLButtonDown(_f, x, y, view)
      @ip.pick(view, x, y)
      f = @ip.face
      unless f
        UI.messagebox('Chưa trúng thanh ngang. Click lại lên mặt thanh.')
        return
      end
      ring = (@ip.instance_path.to_a rescue []).reverse.find { |x| x.respond_to?(:get_attribute) && x.get_attribute(Mai::DICT, 'generated') == 'ring' }
      if ring
        Mai.make_ring(nil, nil, nil, ring)               # nối dây vào vòng có sẵn
      else
        tr = @ip.transformation
        ax = f.edges.max_by(&:length).line[1].transform(tr).normalize   # trục thanh = cạnh dài nhất
        nrm = f.normal.transform(tr).normalize
        Mai.make_ring(@ip.position, ax, nrm)
      end
      Sketchup.active_model.select_tool(nil)
    end
  end

  def self.ring_tool
    model.select_tool(RingTool.new)
  end

  # đo 1 dây bất kỳ (group/component dạng ống): 2 đầu tâm trục + đường kính
  def self.measure_rod(e)
    pts = points_of(e)
    return nil if pts.size < 6
    ax = axis3(pts)
    ts = pts.map { |p| p.x * ax.x + p.y * ax.y + p.z * ax.z }
    tmin, tmax = ts.minmax
    return nil if tmax - tmin < 100.mm
    endc = lambda do |tv|
      sel = pts.each_index.select { |i| (ts[i] - tv).abs < 3.mm }
      Geom::Point3d.new(sel.sum { |i| pts[i].x } / sel.size, sel.sum { |i| pts[i].y } / sel.size,
                        sel.sum { |i| pts[i].z } / sel.size)
    end
    a = endc.call(tmin); b = endc.call(tmax)
    mid = pts.each_index.select { |i| (ts[i] - (tmin + tmax) / 2).abs < (tmax - tmin) * 0.2 }
    dvec = b - a; dvec.normalize!
    rad = mid.map { |i| q = pts[i] - a; t = q.dot(dvec); Math.sqrt([q.length**2 - t * t, 0].max) }.max || 4.mm
    return nil if 2 * rad > 40.mm || (tmax - tmin) < 8 * 2 * rad   # không phải dạng dây mảnh -> bỏ (tránh ăn nhầm tường/cột)
    d = [[2 * rad, 4.mm].max, 30.mm].min
    [a, b, d]
  end

  def self.make_ring(pw, ax, nrm_w, ring = nil)
    if ring
      ents = ring.parent.entities
      unless ents == model.active_entities
        UI.messagebox('Hãy mở đúng group/ngữ cảnh đang chứa vòng và dây, rồi chạy lại.')
        return
      end
      g = lambda { |k| ring.get_attribute(DICT, k) }
      ax = Geom::Vector3d.new(*g.call('ax')); side = Geom::Vector3d.new(*g.call('side'))
      rc = Geom::Point3d.new(*g.call('rc')); big = g.call('big'); th = g.call('th')
      down = Geom::Vector3d.new(*g.call('down'))
      rr2 = UI.inputbox(['Bán kính uốn chỗ dây vắt qua vòng (mm) – 0 = ôm sát (dây căng)'], [model.get_attribute(DICT, 'bend_r', 0).to_s],
                        "Phuc Tools v#{VERSION_NO} – Nối dây vào vòng")
      return unless rr2
      model.set_attribute(DICT, 'bend_r', rr2[0].to_f)
      model.start_operation('Phuc – Nối dây vào vòng', true)
      n_ok = connect_to_ring(ents, ax, side, down, rc, big, th)
      model.commit_operation
      UI.messagebox("Đã nối #{n_ok} dây vào vòng có sẵn.")
      return
    end
    r = UI.inputbox(['Đường kính thanh ngang (mm)', 'Vòng thép – đường kính ngoài (mm)',
                     'Vòng thép – dày sợi (mm)', 'Khoảng hở từ thanh xuống vòng (mm)',
                     'Bán kính uốn chỗ dây vắt qua vòng (mm) – 0 = ôm sát (dây căng)'],
                    [model.get_attribute(DICT, 'rg_rod', 20).to_s, model.get_attribute(DICT, 'rg_D', 60).to_s,
                     model.get_attribute(DICT, 'rg_t', 8).to_s, '30', model.get_attribute(DICT, 'bend_r', 0).to_s],
                    "Phuc Tools v#{VERSION_NO} – Vòng nối dây")
    return unless r
    %w[rg_rod rg_D rg_t].each_with_index { |k, i| model.set_attribute(DICT, k, r[i].to_f) }
    model.set_attribute(DICT, 'bend_r', r[4].to_f)
    inv = model.edit_transform.inverse
    ents = model.active_entities
    # đổi về toạ độ ngữ cảnh đang mở
    p   = pw.transform(inv)
    ax  = ax.transform(inv).normalize
    nrm = nrm_w.transform(inv).normalize
    rr  = mm(r[0]) / 2.0
    big = mm(r[1]) / 2.0 - mm(r[2]) / 2.0
    th  = mm(r[2]) / 2.0
    gap = mm(r[3])
    c   = p.offset(nrm, -rr)                                     # tâm thanh ngang
    k = -ax.z                                              # thành phần (0,0,-1) dọc trục thanh
    down = Geom::Vector3d.new(-ax.x * k, -ax.y * k, -1 - ax.z * k)
    down = Geom::Vector3d.new(0, 0, -1) if down.length < 1e-6
    down.normalize!
    side = (ax * down).normalize

    model.start_operation('Phuc – Vòng nối dây', true)
    grp = ents.add_group; grp.name = 'Vong noi day'
    ge = grp.entities
    # kẹp ôm thanh (collar) dài 40
    cyl(ge, c.offset(ax, -20.mm), ax, rr + 5.mm, 40.mm, 24)
    # tai treo: bản 6mm dưới kẹp, có lỗ chốt
    tab_top = c.offset(down, rr + 3.mm)
    blk(ge, tab_top, ax, side, down, 6.mm, 24.mm, gap)          # tai treo: bản mỏng, mặt ⟂ thanh
    hole = c.offset(down, rr + gap - 7.mm)                       # lỗ tai: trục lỗ // thanh ngang
    # VÒNG THÉP luồn qua lỗ tai -> mặt phẳng vòng CHỨA phương thanh ngang (pháp tuyến = side)
    rc = hole.offset(down, big)
    torus(ge, rc, side, big, th)
    paint_deep!(grp, steel_mat)
    grp.set_attribute(DICT, 'generated', 'ring')
    { 'ax' => ax, 'side' => side, 'down' => down }.each { |k, v| grp.set_attribute(DICT, k, [v.x, v.y, v.z].map(&:to_f)) }
    grp.set_attribute(DICT, 'rc', [rc.x, rc.y, rc.z].map(&:to_f)); grp.set_attribute(DICT, 'big', big.to_f); grp.set_attribute(DICT, 'th', th.to_f)
    n_ok = connect_to_ring(ents, ax, side, down, rc, big, th)
    model.commit_operation
    tip = n_ok.zero? ? 'Mẹo: chọn trước các dây (nét dây hoặc group "Cap xxx") rồi mới bấm nút 8.' : ''
    UI.messagebox("Đã tạo vòng nối và nối #{n_ok} dây vào vòng.\n" + tip)
  end

  def self.connect_to_ring(ents, ax, side, down, rc, big, th)
    n_ok = 0
    bottom = rc.offset(down, big)                                # điểm thấp nhất của sợi vòng

    # gom các dây đang chọn
    items = []
    model.selection.to_a.each do |e|
      next unless e.parent.entities == ents
      if solid_like?(e) && (e.get_attribute(DICT, 'generated') == 'bend' || e.name == 'Cap vat qua vong')
        e.layer = backup_layer                                   # cung cũ -> ẩn, sẽ dựng cung mới
        next
      end
      if e.is_a?(Sketchup::Edge)
        v = e.vertices.min_by { |x| x.position.distance(rc) }
        items << [:edge, e, v, e.other_vertex(v).position, mm(model.get_attribute(DICT, 'cb_d', 8))]
      elsif e.is_a?(Sketchup::Group) && e.get_attribute(DICT, 'generated') == 'cable' && e.get_attribute(DICT, 'lo')
        lo = Geom::Point3d.new(*e.get_attribute(DICT, 'lo')); hi = Geom::Point3d.new(*e.get_attribute(DICT, 'hi'))
        far = lo.distance(rc) < hi.distance(rc) ? hi : lo
        items << [:cable, e, nil, far, mm(e.get_attribute(DICT, 'c_d') || 8)]
      elsif solid_like?(e) && !%w[ring panel].include?(e.get_attribute(DICT, 'generated'))
        m = measure_rod(e)                                       # dây bản cũ / ống bất kỳ
        next unless m
        a, b, d = m
        far = a.distance(rc) < b.distance(rc) ? b : a
        items << [:rod, e, nil, far, d]
      end
    end
    # ===== 2 dây -> 1 DÂY LIỀN luồn qua vòng, vắt cong qua sợi vòng ở đáy (theo phác thảo) =====
    if items.size == 2
      (_, _, _, f1, dc), (_, _, _, f2, _) = items
      w   = bottom                                               # tâm sợi vòng ở đáy
      rb  = th + dc / 2.0                                        # tâm dây nằm trên sợi vòng 1 khoảng rb
      rf  = [mm(model.get_attribute(DICT, 'bend_r', 0)), rb].max  # 0 = ôm sát sợi vòng (dây căng do tải nặng)
      nn  = (f1 - w) * (f2 - w)
      nn  = ax.clone if nn.length < 1e-6
      nn.normalize!
      e1  = Geom::Vector3d.new(0, 0, 1); k = e1.dot(nn)
      e1  = Geom::Vector3d.new(-nn.x * k, -nn.y * k, 1 - nn.z * k).normalize   # "lên" trong mặt phẳng dây
      e2  = (nn * e1).normalize
      cc  = w.offset(e1, rb - rf)                                # tâm cung: đỉnh cung tựa đúng lên sợi vòng
      # dây bên trái ôm sườn trái, dây bên phải ôm sườn phải -> cung luôn vắt QUA ĐỈNH
      left_first = (f1 - cc).dot(e2) <= (f2 - cc).dot(e2)
      tang = lambda do |f, left|
        px = (f - cc).dot(e2); py = (f - cc).dot(e1)
        dd = Math.sqrt(px * px + py * py); phi = Math.atan2(py, px)
        al = Math.acos([rf / dd, 1.0].min)
        c2 = [phi + al, phi - al]
        left ? c2.min_by { |a| Math.cos(a) } : c2.max_by { |a| Math.cos(a) }
      end
      t1 = tang.call(f1, left_first); t2 = tang.call(f2, !left_first)
      tr_, tl_ = left_first ? [t2, t1] : [t1, t2]                # phải -> trái, đi qua 90°
      tl_ += 2 * Math::PI while tl_ < tr_
      tl_ -= 2 * Math::PI while tl_ - tr_ > 2 * Math::PI
      a0, a1 = tr_, tl_
      pt = lambda { |a| cc.offset(e2, rf * Math.cos(a)).offset(e1, rf * Math.sin(a)) }
      arc = bent_tube(ents, cc, nn.reverse, e2, rf, [a0, a1].min, [a0, a1].max, dc / 2.0)
      arc.name = 'Cap vat qua vong'
      arc.set_attribute(DICT, 'generated', 'bend')
      paint_deep!(arc, steel_mat)
      [[items[0], t1], [items[1], t2]].each do |(kind, e, v, far, d_c), ta|
        tp = pt.call(ta)
        opt = { 'd' => to_mm(d_c), 'tb' => 'Không', 'tbpos' => 20, 'plate' => 'Không', 'base' => 'Không' }
        if kind == :cable
          %w[d tb tbpos base].each { |k| opt[k] = e.get_attribute(DICT, 'c_' + k) }
        end
        opt['loop'] = tp.z >= far.z ? 'hi' : 'lo'                # đầu ở vòng: dây chạy thẳng vào cung, không mắt nối
        build_cable(ents, tp, far, opt, kind == :cable ? e.name : 'Cap')
        if kind == :cable then e.erase!                           # cáp do plugin tạo (có lưu) -> thay
        else e.layer = backup_layer                               # nét dây / dây bản cũ -> ẩn backup, không xoá
        end
        n_ok += 1
      end
      items = []
    end

    # 1 dây hoặc >2 dây: mỗi dây có KHUYÊN quàng qua sợi vòng ở đáy
    n = items.size
    items.each_with_index do |(kind, e, v, far, dc), i|
      lr  = [3 * dc, 15.mm].max                                  # bán kính khuyên
      lt  = dc / 2.0
      off = (i - (n - 1) / 2.0) * (2 * lt + 3.mm)
      wire = bottom.offset(ax, off)                              # chỗ khuyên ôm sợi vòng
      dir = far - wire; t = dir.dot(ax)
      dir = Geom::Vector3d.new(dir.x - ax.x * t, dir.y - ax.y * t, dir.z - ax.z * t).normalize
      lc  = wire.offset(dir, lr - th)                            # tâm khuyên: sợi vòng nằm trong khuyên
      lg  = ents.add_group; lg.name = 'Khuyen cap'
      torus(lg.entities, lc, ax, lr, lt, 16)                     # khuyên ⟂ sợi vòng -> móc vào nhau
      paint_deep!(lg, steel_mat)
      endpt = lc.offset(dir, lr)                                 # dây thẳng bắt đầu từ đáy khuyên
      if kind == :edge
        ents.transform_by_vectors([v], [endpt - v.position])
      elsif kind == :rod
        build_cable(ents, endpt, far, { 'd' => to_mm(dc), 'tb' => 'Không', 'tbpos' => 20, 'plate' => 'Không',
                                        'base' => 'Không', 'loop' => endpt.z >= far.z ? 'hi' : 'lo' }, 'Cap')
        e.layer = backup_layer
      else
        opt = {}
        %w[d tb tbpos plate base].each { |k| opt[k] = e.get_attribute(DICT, 'c_' + k) }
        opt['plate'] = 'Không'
        opt['loop']  = endpt.z >= far.z ? 'hi' : 'lo'
        build_cable(ents, endpt, far, opt, e.name)
        e.erase!                                                 # chỉ group cáp DO PLUGIN TẠO
      end
      n_ok += 1
    end
    n_ok
  end

  def self.cable_tool
    all_e = model.selection.grep(Sketchup::Edge)
    edges = all_e.select { |e| e.length > 20.mm && e.faces.empty? }   # CHỈ nét dây rời, không phải cạnh của khối
    skipped = all_e.size - edges.size
    if edges.empty?
      UI.messagebox("Chọn các NÉT DÂY rời (edge không dính mặt nào) rồi bấm nút 7.\n" \
                    "(Bỏ qua #{skipped} cạnh thuộc mặt/khối để không làm mất tường.)\n" \
                    'Dây nằm trong group/component thì mở vào trong rồi chọn – sửa 1 lần, mọi bản sao ăn theo.')
      return
    end
    yn = 'Có|Không'
    r = UI.inputbox(['Đường kính cáp (mm)', 'Tăng đơ giữa dây', 'Vị trí tăng đơ (% tính từ đầu dưới)',
                     'Tai bản mã ở đầu trên (bắt vào gỗ)', 'Bản đế tròn ở đầu dưới',
                     'Giữ nét dây cũ (ẩn vào tag backup)'],
                    [model.get_attribute(DICT, 'cb_d', 8).to_s, 'Có', '20', 'Có', 'Không', 'Có'],
                    ['', yn, '', yn, yn, yn], 'Phuc Tools – Dựng dây cáp')
    return unless r
    d = mm(r[0]); mat = steel_mat
    opt = { 'd' => r[0].to_f, 'tb' => r[1], 'tbpos' => r[2].to_f, 'plate' => r[3], 'base' => r[4] }
    model.start_operation('Phuc – Dựng dây cáp', true)
    edges.each_with_index do |e, i|
      a, b = e.vertices.map(&:position)
      build_cable(e.parent.entities, a, b, opt, format('Cap %03d', i + 1))
      e.layer = backup_layer if r[5] == 'Có'
    end
    model.set_attribute(DICT, 'cb_d', r[0].to_f)
    model.commit_operation
    UI.messagebox("Đã dựng #{edges.size} dây cáp Ø#{r[0]} mm (vật liệu \"Thep khong gi\").\n" \
                  "Bỏ qua #{skipped} cạnh thuộc mặt/khối (không đụng tới).\n" \
                  "Nét dây cũ ẩn trong tag #{BACKUP_TAG}.")
  end

  # =====================================================================
  # [9] RỌ ĐÁ 3D: tường -> rọ thép mảnh + khối 3D THẬT (gạch, bê tông, cuội,
  #     gạch vụn, sỏi, bánh răng gỉ) xếp chèn nhau. Không dùng texture map.
  # =====================================================================
  RD_COLORS = {
    'gach'   => [[160, 78, 50], [178, 94, 58], [146, 66, 44], [188, 110, 70], [132, 60, 42]],
    'betong' => [[150, 146, 138], [130, 126, 120], [168, 162, 150]],
    'cuoi'   => [[190, 176, 150], [166, 156, 138], [140, 132, 122], [200, 190, 172]],
    'vun'    => [[170, 90, 58], [150, 74, 50], [190, 120, 80]],
    'soi'    => [[120, 112, 104], [150, 140, 128], [170, 120, 90]],
    'gear'   => [[118, 54, 32], [134, 64, 38]]
  }.freeze unless defined?(RD_COLORS)
  RD_NAMES = { 'gach' => 'Gach', 'betong' => 'Be tong', 'cuoi' => 'Da cuoi', 'vun' => 'Gach vun',
               'soi' => 'Soi', 'gear' => 'Sat gi' }.freeze unless defined?(RD_NAMES)

  def self.rd_mats
    h = {}
    RD_COLORS.each do |k, list|
      h[k] = list.each_with_index.map do |c, i|
        n = "RD_#{RD_NAMES[k]} #{i + 1}"
        model.materials[n] || model.materials.add(n).tap { |m| m.color = Sketchup::Color.new(*c) }
      end
    end
    h['steel'] = model.materials['RD_Thep luoi'] || model.materials.add('RD_Thep luoi').tap { |m| m.color = Sketchup::Color.new(96, 96, 92) }
    h['dark']  = model.materials['RD_Khe toi']   || model.materials.add('RD_Khe toi').tap { |m| m.color = Sketchup::Color.new(30, 24, 20) }
    h
  end

  # thư viện khối: đọc roda_lib.json -> component definitions (dựng 1 lần, dùng lại)
  def self.rd_library
    require 'json'
    data = JSON.parse(File.read(File.join(File.dirname(MAIN_FILE), 'roda_lib.json')))
    data.each_with_index.map do |p, i|
      name = "RD3_#{p['k']}_#{i}"
      d = model.definitions[name]
      unless d
        d = model.definitions.add(name)
        mesh = Geom::PolygonMesh.new
        pts = p['v'].map { |v| Geom::Point3d.new(v[0].mm, v[1].mm, v[2].mm) }
        p['f'].each { |f| mesh.add_polygon(f.map { |j| pts[j] }) rescue nil }
        d.entities.fill_from_mesh(mesh, true, 0)
        if p['k'] == 'cuoi' || p['k'] == 'soi'                   # cuội: làm mềm cạnh -> tròn
          d.entities.grep(Sketchup::Edge).each do |e|
            fs = e.faces
            next unless fs.size == 2 && fs[0].normal.angle_between(fs[1].normal) < 40.degrees
            e.soft = true; e.smooth = true
          end
        end
      end
      { 'k' => p['k'], 'r' => p['r'].to_f.mm, 'def' => d, 'xy' => p['v'].map { |v| [v[0].mm, v[1].mm] } }
    end + rd_gears
  end

  # bánh răng gỉ 3D: răng + lỗ trục + 5 lỗ
  def self.rd_gears
    [[70, 16], [52, 12]].each_with_index.map do |(rr, nt), gi|
      name = "RD3_gear_#{gi}"
      d = model.definitions[name]
      r = rr.mm
      unless d
        d = model.definitions.add(name)
        pts = []
        nt.times do |k|
          a0 = 2 * Math::PI * k / nt
          [[-0.30, r], [-0.18, r + 12.mm], [0.18, r + 12.mm], [0.30, r]].each do |da, rad|
            a = a0 + da * 2 * Math::PI / nt
            pts << Geom::Point3d.new(rad * Math.cos(a), rad * Math.sin(a), 0)
          end
        end
        f = d.entities.add_face(pts)
        holes = [[0, 0, r * 0.18]] + (0...5).map { |k| a = 2 * Math::PI * k / 5; [r * 0.55 * Math.cos(a), r * 0.55 * Math.sin(a), r * 0.14] }
        holes.each do |hx, hy, hr|
          d.entities.add_circle(Geom::Point3d.new(hx, hy, 0), Z_AXIS, hr, 16)
        end
        d.entities.grep(Sketchup::Face).each { |x| x.erase! if x != f && x.valid? && x.area < Math::PI * (r * 0.2)**2 }
        f = d.entities.grep(Sketchup::Face).max_by(&:area)
        f.reverse! if f.normal.z > 0
        f.pushpull(14.mm)
        f2 = d.entities.grep(Sketchup::Face).max_by { |x| x.bounds.center.z }
        top = d.entities.grep(Sketchup::Face).map { |x| x.bounds.max.z }.max
        d.entities.transform_entities(Geom::Transformation.translation([0, 0, -top]), d.entities.to_a)
      end
      { 'k' => 'gear', 'r' => r + 12.mm, 'def' => d,
        'xy' => (0...16).map { |k| a = 2 * Math::PI * k / 16; [(r + 12.mm) * Math.cos(a), (r + 12.mm) * Math.sin(a)] } }
    end
  end

  # hộp thẳng trục trong hệ (t,l,z) của tường
  def self.gbox(ents, tv, lv, t0, t1, l0, l1, z0, z1)
    pt = lambda { |t, l, z| Geom::Point3d.new(tv.x * t + lv.x * l, tv.y * t + lv.y * l, z) }
    f = ents.add_face(pt[t0, l0, z0], pt[t1, l0, z0], pt[t1, l1, z0], pt[t0, l1, z0])
    f.reverse! if f.normal.dot(Z_AXIS) < 0
    f.pushpull(z1 - z0)
  end

  # xếp khối lên 1 mặt (toạ độ 2D u,v trong khung) -> danh sách [piece, u, v, góc]
  def self.rd_pack(lib, umin, umax, vmin, vmax, dens, rng)
    by = Hash.new { |h, k| h[k] = [] }
    lib.each { |p| by[p['k']] << p }
    weights = [['gach', 0.36], ['betong', 0.26], ['cuoi', 0.20], ['vun', 0.18]]
    area = ((umax - umin) * (vmax - vmin)).to_f / (1000.mm * 1000.mm)
    cell = 40.mm; grid = {}
    free = lambda do |x, y, r, ov|
      gx0 = ((x - r) / cell).floor - 3; gx1 = ((x + r) / cell).floor + 3
      gy0 = ((y - r) / cell).floor - 3; gy1 = ((y + r) / cell).floor + 3
      (gx0..gx1).each { |gx| (gy0..gy1).each { |gy| (grid[[gx, gy]] || []).each { |px, py, pr| return false if Math.hypot(px - x, py - y) < (pr + r) * ov } } }
      true
    end
    out = []
    place = lambda do |p, ov, rmul|
      return if p.nil?
      k = p['k']
      th = k == 'gach' ? rng.rand(-0.35..0.35) + (rng.rand < 0.12 ? Math::PI / 2 : 0) : rng.rand(0.0..2 * Math::PI)
      x = rng.rand(umin..umax); y = rng.rand(vmin..vmax)
      c = Math.cos(th); s = Math.sin(th)
      ok = p['xy'].all? { |px, py| qx = x + px * c - py * s; qy = y + px * s + py * c; qx >= umin && qx <= umax && qy >= vmin && qy <= vmax }
      return unless ok
      r = p['r'] * rmul
      return unless free.call(x, y, r, ov)
      (grid[[(x / cell).floor, (y / cell).floor]] ||= []) << [x, y, r]
      out << [p, x, y, th]
    end
    (area * 0.8 * dens).round.times { place.call(by['gear'].sample(random: rng), 0.62, 0.72) } if rng.rand < area * 0.6
    (area * 8600 * dens).round.times do
      t = rng.rand; acc = 0
      kind = weights.find { |_, w| (acc += w) >= t }&.first || 'gach'
      place.call(by[kind].sample(random: rng), 0.62, 0.72)
    end
    (area * 19000 * dens).round.times do
      place.call(by[rng.rand < 0.6 ? 'soi' : 'vun'].sample(random: rng), 0.9, 0.9)
    end
    out
  end

  def self.gabion
    walls = model.selection.select { |e| solid_like?(e) && e.get_attribute(DICT, 'generated') != 'gabion' }
    if walls.empty?
      UI.messagebox('Chọn các mảng TƯỜNG (group/component) cần biến thành rọ đá 3D, rồi bấm nút 9.')
      return
    end
    lv_opts = 'Cao – cận cảnh|Vừa|Thấp – nhìn xa'
    r = UI.inputbox(['Mức chi tiết', 'Ô lưới (mm)', 'Sợi lưới (mm)', 'Khung viền (mm)',
                     'Xếp đá mặt sau', 'Xếp đá 2 đầu hông'],
                    ['Cao – cận cảnh', '120', '4', '25', 'Có', 'Có'],
                    [lv_opts, '', '', '', 'Có|Không', 'Có|Không'], "Phuc Tools v#{VERSION_NO} – Rọ đá 3D")
    return unless r
    dens = { 'Cao' => 1.0, 'Vừa' => 0.55, 'Thấp' => 0.3 }.find { |k, _| r[0].start_with?(k) }[1]
    sp = mm(r[1]); wd = mm(r[2]); fw = mm(r[3]); back = r[4] == 'Có'; ends = r[5] == 'Có'
    rng = Random.new(2026)
    model.start_operation('Phuc – Rọ đá 3D', true)
    mats = rd_mats
    lib = rd_library
    total = 0
    walls.each_with_index do |e, wi|
      bb = e.definition.bounds
      ti = bb.width <= bb.height ? 0 : 1
      tv = ti == 0 ? X_AXIS : Y_AXIS; lv = ti == 0 ? Y_AXIS : X_AXIS
      tmin = ti == 0 ? bb.min.x : bb.min.y; tmax = ti == 0 ? bb.max.x : bb.max.y
      lmin = ti == 0 ? bb.min.y : bb.min.x; lmax = ti == 0 ? bb.max.y : bb.max.x
      zmin = bb.min.z; zmax = bb.max.z
      g = e.parent.entities.add_group
      g.transformation = e.transformation
      g.name = format('Ro da 3D %02d', wi + 1)
      ge = g.entities
      # lõi tối (khe sâu phía sau đá)
      cg = ge.add_group; cg.name = 'Khe toi'
      depth = [(tmax - tmin) / 2 - 25.mm, 20.mm].max
      gbox(cg.entities, tv, lv, tmin + depth, tmax - depth, lmin + fw, lmax - fw, zmin + fw, zmax - fw) rescue nil
      paint!(cg, mats['dark'])
      # lưới + khung
      mg = ge.add_group; mg.name = 'Luoi thep'; me = mg.entities
      [tmin + wd / 2, tmax - wd / 2].each do |tf|
        l = lmin + fw + sp
        while l < lmax - fw - sp / 3
          gbox(me.add_group.entities, tv, lv, tf - wd / 2, tf + wd / 2, l - wd / 2, l + wd / 2, zmin, zmax); l += sp
        end
        z = zmin + fw + sp
        while z < zmax - fw - sp / 3
          gbox(me.add_group.entities, tv, lv, tf - wd / 2, tf + wd / 2, lmin, lmax, z - wd / 2, z + wd / 2); z += sp
        end
      end
      [lmin + wd / 2, lmax - wd / 2].each do |lf|
        z = zmin + fw + sp
        while z < zmax - fw - sp / 3
          gbox(me.add_group.entities, tv, lv, tmin, tmax, lf - wd / 2, lf + wd / 2, z - wd / 2, z + wd / 2); z += sp
        end
      end
      [tmin, tmax - fw].each do |t0|
        [lmin, lmax - fw].each { |l0| gbox(me.add_group.entities, tv, lv, t0, t0 + fw, l0, l0 + fw, zmin, zmax) }
        [zmin, zmax - fw].each { |z0| gbox(me.add_group.entities, tv, lv, t0, t0 + fw, lmin + fw, lmax - fw, z0, z0 + fw) }
      end
      [lmin, lmax - fw].each do |l0|
        [zmin, zmax - fw].each { |z0| gbox(me.add_group.entities, tv, lv, tmin + fw, tmax - fw, l0, l0 + fw, z0, z0 + fw) }
      end
      paint_deep!(mg, mats['steel'])
      # các mặt cần xếp đá: [điểm gốc trên mặt lưới, trục u, trục v, pháp tuyến ra ngoài, u-range, v-range]
      faces = [[tmin, -1]]
      faces << [tmax, 1] if back
      sg = ge.add_group; sg.name = 'Da 3D'; se = sg.entities
      faces.each do |tf, sgn|
        out = Geom::Vector3d.new(tv.x * sgn, tv.y * sgn, 0)
        rd_pack(lib, lmin + fw, lmax - fw, zmin + fw, zmax - fw, dens, rng).each do |p, u, v, th|
          xa = Geom::Vector3d.new(lv.x * Math.cos(th), lv.y * Math.cos(th), Math.sin(th))
          ya = out * xa
          dz = wd + 6.mm + rng.rand(0.0..16.0).mm
          org = Geom::Point3d.new(tv.x * (tf - sgn * dz) + lv.x * u, tv.y * (tf - sgn * dz) + lv.y * u, v)
          t = Geom::Transformation.axes(org, xa, ya, out) *
              Geom::Transformation.rotation(ORIGIN, X_AXIS, rng.rand(-0.22..0.22)) *
              Geom::Transformation.rotation(ORIGIN, Y_AXIS, rng.rand(-0.22..0.22))
          inst = se.add_instance(p['def'], t)
          inst.material = mats[p['k']].sample(random: rng)
          total += 1
        end
      end
      if ends
        [[lmin, -1], [lmax, 1]].each do |lf, sgn|
          out = Geom::Vector3d.new(lv.x * sgn, lv.y * sgn, 0)
          small = lib.select { |p| %w[soi vun cuoi].include?(p['k']) }
          rd_pack(small, tmin + fw, tmax - fw, zmin + fw, zmax - fw, dens, rng).each do |p, u, v, th|
            xa = Geom::Vector3d.new(tv.x * Math.cos(th), tv.y * Math.cos(th), Math.sin(th))
            ya = out * xa
            dz = wd + 6.mm + rng.rand(0.0..10.0).mm
            org = Geom::Point3d.new(lv.x * (lf - sgn * dz) + tv.x * u, lv.y * (lf - sgn * dz) + tv.y * u, v)
            inst = se.add_instance(p['def'], Geom::Transformation.axes(org, xa, ya, out))
            inst.material = mats[p['k']].sample(random: rng)
            total += 1
          end
        end
      end
      g.set_attribute(DICT, 'generated', 'gabion')
      backup!(e)
    end
    model.commit_operation
    UI.messagebox("Đã dựng #{walls.size} rọ đá 3D với #{total} khối đá/gạch.\n" \
                  "Vật liệu tên RD_… (đổi trong D5 theo tên). Tường cũ ẩn trong tag #{BACKUP_TAG}.")
  end

  # =====================================================================
  # [10] XÁO HƯỚNG COMPONENT: giữ component nhưng mỗi bản sao trông khác
  #      - xoay/lật ngẫu nhiên quanh TÂM (vị trí, khung bao giữ nguyên)
  #      - tạo N biến thể definition, mỗi biến thể dịch texture ngẫu nhiên
  # =====================================================================
  # xoay TOÀN BỘ map quanh tâm khối theo góc (bội số 90°), giữ tỉ lệ thật của ảnh -> không lộ mép cắt
  def self.rotate_texture(defn, inst_mat, ang)
    cen = defn.bounds.center
    ca = Math.cos(ang); sa = Math.sin(ang)
    walk = lambda do |ents|
      ents.each do |x|
        if x.is_a?(Sketchup::Face)
          m = x.material || inst_mat
          next unless m && m.texture
          x.material = m unless x.material
          tw = Sketchup.create_texture_writer
          uvh = x.get_UVHelper(true, false, tw)
          w = m.texture.width.to_f; h = m.texture.height.to_f       # kích thước ảnh trong mô hình
          c3 = cen.project_to_plane(x.plane)
          qc = uvh.get_front_UVQ(c3); cu = qc.x / qc.z * w; cv = qc.y / qc.z * h
          pairs = []
          x.vertices.first(3).map(&:position).each do |pt|
            q = uvh.get_front_UVQ(pt); u = q.x / q.z * w - cu; v = q.y / q.z * h - cv
            ru = u * ca - v * sa + cu; rv = u * sa + v * ca + cv
            pairs << pt << Geom::Point3d.new(ru / w, rv / h, 0)
          end
          x.position_material(m, pairs, true) rescue nil
        elsif solid_like?(x)
          walk.call(x.definition.entities)
        end
      end
    end
    walk.call(defn.entities)
  end

  def self.shift_texture(defn, inst_mat, rng)
    du = rng.rand; dv = rng.rand
    walk = lambda do |ents|
      ents.each do |x|
        if x.is_a?(Sketchup::Face)
          m = x.material || inst_mat
          next unless m && m.texture
          x.material = m unless x.material
          tw = Sketchup.create_texture_writer
          uvh = x.get_UVHelper(true, false, tw)
          vs = x.vertices.first(3).map(&:position)
          pairs = []
          vs.each do |pt|
            q = uvh.get_front_UVQ(pt)
            pairs << pt << Geom::Point3d.new(q.x / q.z + du, q.y / q.z + dv, 0)
          end
          x.position_material(m, pairs, true) rescue nil
        elsif solid_like?(x)
          walk.call(x.definition.entities)
        end
      end
    end
    walk.call(defn.entities)
  end

  def self.shuffle_comps
    insts = model.selection.grep(Sketchup::ComponentInstance)
    if insts.empty?
      UI.messagebox('Chọn các bản sao COMPONENT (ví dụ cả hàng tường rọ đá) rồi bấm nút 10.')
      return
    end
    yn = 'Có|Không'
    r = UI.inputbox(['Việc cần làm', 'Lật trái ↔ phải ngẫu nhiên', 'Xoay 180° (đổi mặt trước/sau)',
                     'Lộn ngược trên ↔ dưới', 'Số biến thể texture (1 = không tạo)', 'Kiểu biến thể texture'],
                    ['Xáo ngẫu nhiên', 'Có', 'Có', 'Không', '4', 'Xoay map 90° (0/90/180/270)'],
                    ['Xáo ngẫu nhiên|Trả về như gốc', yn, yn, yn, '', 'Xoay map 90° (0/90/180/270)|Dịch ngẫu nhiên (cần ảnh liền mép)'], "Phuc Tools v#{VERSION_NO} – Xáo hướng component")
    return unless r
    model.start_operation('Phuc – Xáo hướng component', true)
    if r[0].start_with?('Trả')
      insts.each do |e|
        if (t = e.get_attribute(DICT, 'sh_tr')) then e.transformation = Geom::Transformation.new(t) end
        if (dn = e.get_attribute(DICT, 'sh_def')) && (d0 = model.definitions[dn]) then e.definition = d0 end
      end
      model.commit_operation
      UI.messagebox("Đã trả #{insts.size} bản sao về hướng và component gốc.")
      return
    end
    rng = Random.new
    # Mảng đá nằm TRONG component cha lặp lại? -> tách ra ngoài, mỗi vị trí 1 bản riêng
    path = model.active_path || []
    host = path.last
    if host.is_a?(Sketchup::ComponentInstance) && host.definition.count_instances > 1
      q = UI.messagebox("Các mảng này nằm trong component cha \"#{host.definition.name}\" " \
                        "(#{host.definition.count_instances} bản sao), nên xáo bên trong sẽ đổi y hệt ở mọi bản sao.\n\n" \
                        'Tách các mảng ra ngoài (mỗi vị trí 1 bản sao riêng, vẫn là component) để xáo độc lập?', MB_YESNO)
      if q == IDYES
        lifted = []
        host.definition.instances.each do |par|
          dst = par.parent.entities
          insts.each do |e|
            c = dst.add_instance(e.definition, par.transformation * e.transformation)
            c.material = e.material
            c.name = e.name
            lifted << c
          end
        end
        insts.each { |e| e.layer = backup_layer }            # bản trong cha -> ẩn, không xoá
        insts = lifted
      end
    end
    # nhóm theo definition gốc -> tạo biến thể texture
    nvar = [r[4].to_i, 1].max
    insts.group_by(&:definition).each do |defn, list|
      list.each do |e|
        e.set_attribute(DICT, 'sh_tr', e.transformation.to_a) unless e.get_attribute(DICT, 'sh_tr')
        e.set_attribute(DICT, 'sh_def', defn.name) unless e.get_attribute(DICT, 'sh_def')
      end
      variants = [defn]
      if nvar > 1
        src = list.first
        (nvar - 1).times do |vi|
          tmp = src.parent.entities.add_instance(defn, src.transformation)
          tmp.make_unique                                    # definition mới = bản sao của gốc
          nd = tmp.definition
          nd.name = model.definitions.unique_name(defn.name + ' (bien the)')
          if r[5].start_with?('Xoay') then rotate_texture(nd, src.material, (vi + 1) * Math::PI / 2)
          else shift_texture(nd, src.material, rng)
          end
          variants << nd
          tmp.erase!                                         # chỉ xoá bản sao tạm vừa tạo
        end
      end
      list.shuffle(random: rng).each_with_index { |e, i| e.definition = variants[i % variants.size] }
    end
    # xoay / lật ngẫu nhiên quanh tâm khung bao (toạ độ local)
    insts.each do |e|
      bb = e.definition.bounds; c = bb.center
      ti_x = bb.width <= bb.height                           # trục dày = X hay Y
      tv = ti_x ? X_AXIS : Y_AXIS; lv = ti_x ? Y_AXIS : X_AXIS
      t = Geom::Transformation.new
      t = Geom::Transformation.scaling(c, ti_x ? 1 : -1, ti_x ? -1 : 1, 1) * t if r[1] == 'Có' && rng.rand < 0.5
      t = Geom::Transformation.rotation(c, Z_AXIS, Math::PI) * t if r[2] == 'Có' && rng.rand < 0.5
      t = Geom::Transformation.rotation(c, tv, Math::PI) * t if r[3] == 'Có' && rng.rand < 0.5
      e.transformation = Geom::Transformation.new(e.get_attribute(DICT, 'sh_tr')) * t
    end
    model.commit_operation
    UI.messagebox("Đã xáo #{insts.size} bản sao (#{nvar} biến thể texture). Vẫn là component.\n" \
                  'Nếu vừa tách khỏi component cha: thoát ra ngoài (Esc / click ra ngoài) để thấy kết quả.\n' \
                  'Muốn trả lại: chọn lại các bản sao → nút 10 → "Trả về như gốc".')
  end

  # =====================================================================
  # [11] BỌC LƯỚI THÉP: lồng lưới 3D trên 6 mặt khối + khung 12 cạnh
  #      mỗi sợi = 1 bản sao component sợi thép tròn (kéo dài) -> nhẹ file
  # =====================================================================
  def self.wire_def(d)
    name = format('RD_Soi thep D%.1f', to_mm(d))
    df = model.definitions[name]
    return df if df
    df = model.definitions.add(name)
    e = df.entities.add_circle(ORIGIN, X_AXIS, d / 2.0, 8)
    f = df.entities.add_face(e)
    f.pushpull(f.normal.x > 0 ? 1000.mm : -1000.mm)
    df.entities.grep(Sketchup::Edge).each { |x| x.soft = x.smooth = true if x.line[1].parallel?(X_AXIS) }
    df
  end

  # đặt 1 sợi từ a -> b
  def self.wire(ents, df, a, b, mat)
    v = b - a; len = v.length
    return if len < 1.mm
    v.normalize!
    u = v.parallel?(Z_AXIS) ? X_AXIS : Z_AXIS
    y = (u * v).normalize; z = v * y
    t = Geom::Transformation.axes(a, v, y, z) * Geom::Transformation.scaling(len / 1000.mm, 1, 1)
    i = ents.add_instance(df, t); i.material = mat
  end

  def self.wrap_mesh
    sel = model.selection.select { |e| solid_like?(e) }
    if sel.empty?
      UI.messagebox('Chọn các KHỐI (group/component) cần bọc lưới thép, rồi bấm nút 11.')
      return
    end
    yn = 'Có|Không'
    r = UI.inputbox(['Ô lưới (mm)', 'Sợi lưới Ø (mm)', 'Khung 12 cạnh Ø (mm) – 0 = không có',
                     'Cách mặt khối (mm)', 'Bọc mặt trên + mặt dưới'],
                    [model.get_attribute(DICT, 'wm_sp', 100).to_s, model.get_attribute(DICT, 'wm_d', 4).to_s,
                     model.get_attribute(DICT, 'wm_f', 10).to_s, '3', 'Có'],
                    ['', '', '', '', yn], "Phuc Tools v#{VERSION_NO} – Bọc lưới thép")
    return unless r
    %w[wm_sp wm_d wm_f].each_with_index { |k, i| model.set_attribute(DICT, k, r[i].to_f) }
    sp = mm(r[0]); d = mm(r[1]); fd = mm(r[2]); gap = mm(r[3]); caps = r[4] == 'Có'
    model.start_operation('Phuc – Bọc lưới thép', true)
    steel = model.materials['RD_Thep luoi'] || model.materials.add('RD_Thep luoi').tap { |m| m.color = Sketchup::Color.new(150, 150, 146) }
    wd  = wire_def(d)
    wf  = fd > 0 ? wire_def(fd) : nil
    done = {}; n_wire = 0
    sel.each do |e|
      df = e.definition
      next if done[df]
      done[df] = true
      old = df.entities.grep(Sketchup::Group).find { |g| g.get_attribute(DICT, 'generated') == 'wiremesh' }
      old.erase! if old                                     # chỉ thay lưới DO PLUGIN TẠO trước đó
      bb = Geom::BoundingBox.new
      df.entities.each { |x| bb.add(x.bounds) unless x.is_a?(Sketchup::Group) && x.get_attribute(DICT, 'generated') == 'wiremesh' }
      o  = gap + d / 2.0
      mn = [bb.min.x - o, bb.min.y - o, bb.min.z - o]; mx = [bb.max.x + o, bb.max.y + o, bb.max.z + o]
      g = df.entities.add_group; g.name = 'Luoi boc thep'; g.set_attribute(DICT, 'generated', 'wiremesh')
      ge = g.entities
      pt = lambda { |c| Geom::Point3d.new(*c) }
      steps = lambda do |a, b|
        n = [((b - a) / sp).round, 1].max
        (1...n).map { |k| a + (b - a) * k / n }
      end
      # 3 cặp mặt: mặt ⟂ trục ax, lưới gồm sợi dọc 2 trục còn lại
      [0, 1, 2].each do |ax|
        next if ax == 2 && !caps
        others = [0, 1, 2] - [ax]
        [mn[ax], mx[ax]].each do |pv|
          others.each do |along|
            across = (others - [along]).first
            steps.call(mn[across], mx[across]).each do |c|
              a = [0, 0, 0]; b = [0, 0, 0]
              a[ax] = b[ax] = pv; a[across] = b[across] = c
              a[along] = mn[along]; b[along] = mx[along]
              wire(ge, wd, pt.call(a), pt.call(b), steel); n_wire += 1
            end
          end
        end
      end
      if wf                                                  # khung 12 cạnh
        [0, 1, 2].each do |along|
          others = [0, 1, 2] - [along]
          [mn[others[0]], mx[others[0]]].each do |p0|
            [mn[others[1]], mx[others[1]]].each do |p1|
              a = [0, 0, 0]; b = [0, 0, 0]
              a[others[0]] = b[others[0]] = p0; a[others[1]] = b[others[1]] = p1
              a[along] = mn[along]; b[along] = mx[along]
              wire(ge, wf, pt.call(a), pt.call(b), steel)
            end
          end
        end
      end
    end
    model.commit_operation
    UI.messagebox("Đã bọc lưới cho #{done.size} khối/definition (#{n_wire} sợi mỗi lượt).\n" \
                  'Component: lưới nằm TRONG component -> mọi bản sao ăn theo. Chạy lại để đổi ô lưới.')
  end

  # =====================================================================
  # [12] KHỐI CẦU: click tâm -> nhập bán kính -> cầu / nửa cầu mịn (component)
  # =====================================================================
  class SphereTool
    def activate
      @ip = Sketchup::InputPoint.new
      Sketchup.status_text = 'Click chọn TÂM khối cầu (bắt điểm được như bình thường).'
    end

    def onMouseMove(_f, x, y, view)
      @ip.pick(view, x, y); view.tooltip = @ip.tooltip; view.invalidate
    end

    def draw(view)
      @ip.draw(view) if @ip.valid?
    end

    def onLButtonDown(_f, x, y, view)
      @ip.pick(view, x, y)
      return unless @ip.valid?
      Mai.make_sphere(@ip.position)
      Sketchup.active_model.select_tool(nil)
    end
  end

  def self.sphere_tool
    model.select_tool(SphereTool.new)
  end

  def self.sphere_def(r, segs, half)
    name = format('Khoi cau R%g %s %d', to_mm(r), half ? 'nua' : 'tron', segs)
    d = model.definitions[name]
    return d if d
    d = model.definitions.add(name)
    nlat = segs / 2
    lat0 = half ? nlat / 2 : 0                       # nửa cầu: chỉ lấy từ xích đạo lên
    mesh = Geom::PolygonMesh.new
    pt = lambda do |i, j|                            # i: vĩ độ 0..nlat (từ cực dưới), j: kinh độ
      phi = -Math::PI / 2 + Math::PI * i / nlat
      th  = 2 * Math::PI * j / segs
      Geom::Point3d.new(r * Math.cos(phi) * Math.cos(th), r * Math.cos(phi) * Math.sin(th), r * Math.sin(phi))
    end
    (lat0...nlat).each do |i|
      segs.times do |j|
        a = pt.call(i, j); b = pt.call(i, j + 1); c = pt.call(i + 1, j + 1); e = pt.call(i + 1, j)
        if i.zero?           then mesh.add_polygon(a, c, e)          # cực dưới: tam giác
        elsif i == nlat - 1  then mesh.add_polygon(a, b, e)          # cực trên: tam giác
        else mesh.add_polygon(a, b, c, e)
        end
      end
    end
    d.entities.add_faces_from_mesh(mesh, Geom::PolygonMesh::AUTO_SOFTEN | Geom::PolygonMesh::SMOOTH_SOFT_EDGES)
    if half                                          # đáy phẳng cho nửa cầu
      ring = (0...segs).map { |j| pt.call(lat0, j) }
      f = d.entities.add_face(ring)
      f.reverse! if f.normal.z > 0
    end
    d
  end

  def self.make_sphere(pw)
    r = UI.inputbox(['Bán kính (mm)', 'Độ mịn (số cạnh vòng, 12–96)', 'Kiểu', 'Đặt tâm ở',
                     'Vật liệu'],
                    [model.get_attribute(DICT, 'sp_r', 500).to_s, model.get_attribute(DICT, 'sp_n', 48).to_s,
                     'Cầu tròn', 'Điểm vừa click', NO_MAT],
                    ['', '', 'Cầu tròn|Nửa cầu (vòm)', 'Điểm vừa click|Điểm click là đáy (cầu nằm trên mặt)',
                     material_names.join('|')], "Phuc Tools v#{VERSION_NO} – Khối cầu")
    return unless r
    rad = mm(r[0]); return if rad <= 0
    segs = [[r[1].to_i, 12].max, 96].min; segs += 1 if segs.odd?
    half = r[2].start_with?('Nửa')
    model.set_attribute(DICT, 'sp_r', r[0].to_f); model.set_attribute(DICT, 'sp_n', segs)
    p = pw.transform(model.edit_transform.inverse)               # về toạ độ ngữ cảnh đang mở
    p = p.offset(Z_AXIS, rad) if r[3].start_with?('Điểm click là đáy') && !half
    model.start_operation('Phuc – Khối cầu', true)
    inst = model.active_entities.add_instance(sphere_def(rad, segs, half), Geom::Transformation.translation(p))
    m = find_mat(r[4]); inst.material = m if m
    model.selection.clear; model.selection.add(inst)
    model.commit_operation
  end

  # =====================================================================
  # [13] DÁN MẶT DỰNG: khối trắng -> texture mặt đứng khớp tầng + mái
  #      tự phân cao tầng / thấp tầng theo chiều cao, mỗi công trình 1 kiểu ngẫu nhiên
  # =====================================================================
  FACADES = {   # tên ảnh => [rộng ô ảnh (m), cao ô ảnh (m)]  (ô ảnh = n bước cột x n tầng)
    'CT1_kinh_van_phong'      => [10.8, 11.7], 'CT2_can_ho_be_tong'   => [9.9, 9.6],
    'CT3_luoi_trang_kinh_toi' => [12.0, 10.2], 'CT4_lam_dung_dat_nung' => [10.8, 10.8],
    'TT1_tuong_vang_nhat'     => [10.8, 7.2],  'TT2_gach_nau'          => [10.8, 7.2]
  }.freeze unless defined?(FACADES)

  def self.fac_mat(name, w, h, file = nil)
    m = model.materials["MD_#{name}"] || model.materials.add("MD_#{name}")
    m.texture = file || File.join(File.dirname(MAIN_FILE), 'facade', name + '.jpg')
    m.texture.size = [w, h]
    m
  end

  # dán 1 mặt đứng: u dọc mặt theo phương ngang, v theo trục Z, gốc v = chân công trình
  def self.map_wall(f, m, base_z, uoff)
    n = f.normal
    h = Geom::Vector3d.new(-n.y, n.x, 0)
    return if h.length < 1e-6
    h.normalize!
    pts = f.outer_loop.vertices.map(&:position)
    umin = pts.map { |p| p.x * h.x + p.y * h.y }.min
    p0 = pts.min_by { |p| p.x * h.x + p.y * h.y }
    p0 = Geom::Point3d.new(p0.x, p0.y, base_z)
    w = m.texture.width; hh = m.texture.height
    pairs = [p0, Geom::Point3d.new(uoff, 0, 0),
             p0.offset(h, w), Geom::Point3d.new(uoff + 1, 0, 0),
             p0.offset(Z_AXIS, hh), Geom::Point3d.new(uoff, 1, 0)]
    f.position_material(m, pairs, true) rescue (f.material = m)
  end

  def self.facade
    sel = model.selection.select { |e| solid_like?(e) || e.is_a?(Sketchup::Face) }
    if sel.empty?
      UI.messagebox('Chọn các KHỐI công trình (group/component hoặc mặt) rồi bấm nút 13.')
      return
    end
    hi = FACADES.keys.select { |k| k.start_with?('CT') }
    lo = FACADES.keys.select { |k| k.start_with?('TT') }
    r = UI.inputbox(['Ngưỡng cao tầng (m) – cao hơn là cao tầng', 'Mặt dựng cao tầng', 'Mặt dựng thấp tầng',
                     'Dán mái (mặt trên)', 'Dùng ảnh của tôi thay cho bộ có sẵn'],
                    ['25', 'Ngẫu nhiên', 'Ngẫu nhiên', 'Có', 'Không'],
                    ['', (['Ngẫu nhiên'] + hi).join('|'), (['Ngẫu nhiên'] + lo).join('|'), 'Có|Không', 'Không|Có'],
                    "Phuc Tools v#{VERSION_NO} – Dán mặt dựng")
    return unless r
    thr = r[0].to_f * 1000.mm
    custom = nil
    if r[4] == 'Có'
      file = UI.openpanel('Chọn ảnh mặt dựng', '', 'Ảnh|*.jpg;*.jpeg;*.png;*.tif||')
      return unless file
      q = UI.inputbox(['Ảnh này rộng bao nhiêu mét (theo thực tế)', 'Ảnh này cao bao nhiêu mét'], ['10', '10'],
                      'Kích thước thật của ảnh')
      return unless q
      custom = fac_mat(File.basename(file, '.*'), q[0].to_f * 1000.mm, q[1].to_f * 1000.mm, file)
    end
    rng = Random.new
    model.start_operation('Phuc – Dán mặt dựng', true)
    roof = r[3] == 'Có' ? fac_mat('MAI_be_tong', 6000.mm, 6000.mm, File.join(File.dirname(MAIN_FILE), 'facade', 'MAI_be_tong.jpg')) : nil
    mats = {}
    get = lambda { |k| mats[k] ||= fac_mat(k, FACADES[k][0] * 1000.mm, FACADES[k][1] * 1000.mm) }
    done = {}; n_b = 0
    paint_faces = lambda do |faces, height, base_z|
      m = custom || begin
        pool = height > thr ? (r[1] == 'Ngẫu nhiên' ? hi : [r[1]]) : (r[2] == 'Ngẫu nhiên' ? lo : [r[2]])
        get.call(pool.sample(random: rng))
      end
      uoff = rng.rand(0..5) / 3.0                            # lệch theo bước cột -> các khối không giống hệt
      faces.each do |f|
        nz = f.normal.z
        if nz > 0.7 then (f.material = roof if roof)
        elsif nz.abs < 0.3 then map_wall(f, m, base_z, uoff)
        end
      end
      n_b += 1
    end
    sel.each do |e|
      if e.is_a?(Sketchup::Face)
        paint_faces.call([e], 0, e.bounds.min.z)
        next
      end
      df = e.definition
      next if done[df]
      done[df] = true
      bb = df.bounds
      # khối có nhiều toà con lồng bên trong -> xử lý từng toà
      kids = df.entities.select { |x| solid_like?(x) }
      if kids.size > 1 && df.entities.grep(Sketchup::Face).empty?
        kids.each do |k|
          next if done[k.definition]
          done[k.definition] = true
          kb = k.definition.bounds
          paint_faces.call(k.definition.entities.grep(Sketchup::Face), kb.depth, kb.min.z)
        end
      else
        paint_faces.call(df.entities.grep(Sketchup::Face), bb.depth, bb.min.z)
      end
    end
    model.commit_operation
    UI.messagebox("Đã dán mặt dựng cho #{n_b} công trình.\nVật liệu tên MD_… (thay trong D5 theo tên).")
  end

  MAIN_FILE = __FILE__.dup.force_encoding('UTF-8') unless defined?(MAIN_FILE)
end
end
end
