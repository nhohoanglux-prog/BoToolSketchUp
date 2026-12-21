# encoding: UTF-8
# LENH: Ghi diện tích + độ dày từng tường (v2, 2026-12-21)
# Thả file vào SketchUp (hoặc tool "Chạy file .rb"). Không cần chọn gì. Ctrl+Z = 1 bước trả lại.
#
# QUY TẮC CỨNG CỦA PHÚC: TƯỜNG CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG.
#  - Tool CHỈ ĐỌC tường. Chữ "A1: 9,92 m² · dày 200 mm" + Dimension độ dày nằm trong MỘT group riêng
#    "Chú thích diện tích tường" (tag cùng tên) đặt ngoài, sát mặt lớn của từng tường. Xoá group đó là hết.
#  - Trước và sau so từng tường: số mặt, số cạnh, tổng diện tích, vị trí, hộp bao. Khác thì báo.
#
# CÁCH TÌM TƯỜNG (v2, sửa lỗi v1 chỉ ra D, L, M):
#  1. Tường = group/component DẠNG TẤM (dày <= 0,6 m, rộng >= 0,5 m) mà bên trong có chữ tên:
#     group/component con (chữ 3D) hoặc Text, hoặc chính nó đặt tên kiểu A1, H2, i2, "Tường C3".
#  2. Chữ 3D thường không đọc được thành chữ. Khi đó tường tên "?1, ?2..." (xếp theo vị trí) kèm bảng
#     đối chiếu: tên group, tên definition, tên các group con, toạ độ tâm. Tên thật ghi vào Google Sheet sau.
#  3. Không đủ tường theo cách 1 (< 3) thì nhận mọi tấm mỏng rộng >= 0,5 m (cách dự phòng, ghi rõ trong báo cáo).
#  4. In ra danh sách các group/component cấp ngoài đã duyệt và lý do bỏ qua.
# DIỆN TÍCH = tổng các mặt cùng hướng với mặt lớn nhất, lấy PHÍA LỚN HƠN (dự trù hao hụt). Mặt cạnh dày
#    và mặt mỏng ở mép bị bỏ qua (có ghi diện tích bỏ qua). Độ dày = khoảng cách hai mặt chính.
# shortcut: tâm chữ = trọng tâm mặt lớn nhất; chữ không đi theo nếu dời tường sau này; CHƯA chạy trên SketchUp thật.
require 'tmpdir'

module PhucDienTichTuong
  TAG = 'PhucDienTich'.freeze
  M2 = 0.0254 * 0.0254
  MAX_NUT = 30_000

  def self.re_name
    /\A\s*(?:t.{1,3}ng\s+)?([A-Za-z])\s*[-_. ]?\s*(\d*)\s*(?:[^A-Za-z0-9].*)?\z/
  end

  def self.fmt(a)
    format('%.2f', a).tr('.', ',')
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

  # kích thước (m) đã nhân tỉ lệ thế giới, xếp tăng dần
  def self.dims(e, world)
    bb = e.definition.bounds
    [bb.width * world.xscale, bb.height * world.yscale, bb.depth * world.zscale].map { |v| v.abs * 0.0254 }.sort
  end

  # tên từ chữ bên trong: group/component con, Text (tối đa 2 cấp)
  def self.child_label(e, depth = 0)
    ents(e).each do |c|
      if c.is_a?(Sketchup::Text)
        n = ten_chuan(c.text)
        return n if n
      elsif container?(c)
        n = ten_chuan(part_name(c))
        return n if n
        if depth < 1
          n = child_label(c, depth + 1)
          return n if n
        end
      end
    end
    nil
  end

  def self.co_con?(e)
    ents(e).any? { |c| container?(c) || c.is_a?(Sketchup::Text) }
  end

  def self.co_mat?(e)
    ents(e).any? { |c| c.is_a?(Sketchup::Face) || (container?(c) && co_mat?(c)) }
  end

  def self.an?(e)
    e.hidden? || (e.layer && !e.layer.visible?)
  end

  # st: {tuong: [[inst, world, ten, nguon]], bo: [[tên, dims, lý do]], seen: n}
  def self.quet(entities, tr, depth, st, chat)
    entities.each do |e|
      next unless container?(e)
      return if st[:seen] > MAX_NUT
      st[:seen] += 1
      t = tr * e.transformation
      top = depth.zero?
      if an?(e)
        st[:bo] << [part_name(e), nil, 'đang ẩn'] if top
        next
      end
      d = dims(e, t)
      mong = d[0] <= 0.6 && d[1] >= 0.5 && d[2] <= 15
      ten = ten_chuan(part_name(e))
      nguon = ten ? 'tên group' : nil
      if ten.nil? && mong
        ten = child_label(e)
        nguon = 'tên chữ bên trong' if ten
      end
      if mong && co_mat?(e) && (chat ? (ten || co_con?(e)) : true)
        st[:tuong] << [e, t, ten, nguon || (chat ? 'chữ 3D (không đọc được)' : 'tấm mỏng')]
      else
        if top
          ly = if !mong
                 "không phải tấm mỏng (#{d.map { |v| format('%.2f', v) }.join('x')} m)"
               elsif !co_mat?(e)
                 'không có mặt'
               else
                 'không thấy chữ tên bên trong'
               end
          st[:bo] << [part_name(e), d, ly]
        end
        quet(ents(e), t, depth + 1, st, chat) if depth < 4
      end
    end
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
    best = info.max_by { |i| i[2] }
    return nil if best[2] <= 0
    n0 = best[3]
    pos = info.select { |i| i[3].dot(n0) > 0.98 }
    neg = info.select { |i| i[3].dot(n0) < -0.98 }
    sp = pos.inject(0.0) { |s, i| s + i[2] }
    sn = neg.inject(0.0) { |s, i| s + i[2] }
    side = sp >= sn ? pos : neg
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
    big = side.max_by { |i| i[2] }
    f = big[0]
    tr = big[1]
    mesh = f.mesh
    cx = cy = cz = at = 0.0
    mesh.polygons.each do |poly|
      p0, p1, p2 = poly.map(&:abs).first(3).map { |i| mesh.point_at(i) }
      ar = (p1 - p0).cross(p2 - p0).length / 2.0
      cx += ar * (p0.x + p1.x + p2.x) / 3.0
      cy += ar * (p0.y + p1.y + p2.y) / 3.0
      cz += ar * (p0.z + p1.z + p2.z) / 3.0
      at += ar
    end
    return nil if at <= 0
    nl = f.normal.transform(tr)
    nl.normalize! if nl.length > 0
    tong = info.inject(0.0) { |t, i| t + i[2] }
    {
      day: day, deu: deu, n0: n0, huong: (side.equal?(pos) ? -1 : 1),
      vtx: (tr * f.vertices.first.position), pos: sp, neg: sn, bo: tong - sp - sn,
      area: [sp, sn].max, pt: (tr * Geom::Point3d.new(cx / at, cy / at, cz / at)), nrm: nl, faces: info.size
    }
  end

  def self.day_txt(m)
    return '' if m[:day].nil?
    " · dày #{(m[:day] * 1000).round} mm#{m[:deu] ? '' : ' (không đều)'}"
  end

  def self.ghi_dim(gr, world, m)
    return if m[:day].nil? || m[:day] < 0.001
    a = world * m[:vtx]
    v = m[:n0].clone
    v.length = m[:day] / 0.0254
    v.reverse! if m[:huong] < 0
    b = a.offset(v)
    side = v.cross(Geom::Vector3d.new(0, 0, 1))
    side = v.cross(Geom::Vector3d.new(1, 0, 0)) if side.length < 1e-6
    side.length = 0.3 / 0.0254
    gr.entities.add_dimension_linear(a, b, side)
  rescue StandardError
    nil
  end

  def self.nhom(model)
    model.entities.grep(Sketchup::Group).select { |g| g.get_attribute(TAG, 'nhom') }
  end

  def self.tim_tuong(model)
    st = { tuong: [], bo: [], seen: 0 }
    quet(model.entities, Geom::Transformation.new, 0, st, true)
    dp = false
    if st[:tuong].size < 3
      st = { tuong: [], bo: [], seen: 0 }
      quet(model.entities, Geom::Transformation.new, 0, st, false)
      dp = true
    end
    # đặt tên ?k cho tường chưa có tên, theo vị trí (x rồi y)
    chua = st[:tuong].select { |w| w[2].nil? }
    chua.sort_by! do |w|
      c = w[1] * w[0].definition.bounds.center
      [(c.x * 0.0254).round(0), (c.y * 0.0254).round(1)]
    end
    chua.each_with_index { |w, i| w[2] = "?#{i + 1}" }
    [st, dp]
  end

  def self.run
    model = Sketchup.active_model
    st, dp = tim_tuong(model)
    walls = st[:tuong]
    if walls.empty?
      UI.messagebox("Không thấy tường nào (đã duyệt #{st[:seen]} group/component).\nLý do bỏ qua xem Ruby Console (Window > Ruby Console).")
      st[:bo].first(60).each { |b| puts "BỎ QUA #{b[0].inspect}: #{b[2]}" }
      return
    end

    co_san = nhom(model)
    xoa = false
    unless co_san.empty?
      r = UI.messagebox("Đã có chú thích diện tích.\nCó = cập nhật lại.\nKhông = xoá chú thích (tường không đụng tới).", MB_YESNOCANCEL)
      return if r == IDCANCEL
      xoa = (r == IDNO)
    end

    rows = []
    loi = []
    truoc = walls.map { |w| full_sig(w[0]) }
    model.start_operation(xoa ? 'Xoá chú thích diện tích' : 'Ghi diện tích tường', true)
    begin
      co_san.each(&:erase!)
      unless xoa
        gr = model.entities.add_group
        gr.name = 'Chú thích diện tích tường'
        gr.set_attribute(TAG, 'nhom', true)
        tag = model.layers['Chú thích diện tích tường'] || model.layers.add('Chú thích diện tích tường')
        gr.layer = tag
        walls.each_with_index do |(inst, world, name, nguon), i|
          Sketchup.status_text = "Diện tích tường #{i + 1}/#{walls.size}: #{name}"
          m = measure(inst, world)
          if m.nil?
            loi << "#{name}: không có mặt nào để đo"
            next
          end
          pw = world * m[:pt]
          nw = m[:nrm].transform(world)
          nw.normalize! if nw.length > 0
          gr.entities.add_text("#{name}: #{fmt(m[:area])} m²#{day_txt(m)}", pw.offset(nw, 0.5))
          ghi_dim(gr, world, m)
          rows << [name, m[:pos], m[:neg], m[:area], m[:bo], m[:day], m[:deu], nguon, inst, world]
        end
      end
      model.commit_operation
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
      return
    end
    walls.each_with_index { |w, i| loi << "#{w[2]}: HÌNH BỊ ĐỔI" if full_sig(w[0]) != truoc[i] }

    if xoa
      UI.messagebox('Đã xoá chú thích diện tích. Tường không đụng tới.')
      return
    end

    out = ["Tên\tMặt 1 (m2)\tMặt 2 (m2)\tLấy (m2)\tDày (mm)\tMặt cạnh/mỏng BỎ QUA (m2)\tNguồn tên"]
    gop = {}
    rows.each do |n, a, b, c, bo, day, deu, nguon, _inst, _w|
      g = (gop[n] ||= { sl: 0, max: 0.0 })
      g[:sl] += 1
      g[:max] = [g[:max], c].max
      out << "#{n}\t#{fmt(a)}\t#{fmt(b)}\t#{fmt(c)}\t#{day ? (day * 1000).round.to_s + (deu ? '' : ' (không đều)') : 'không đo được'}\t#{fmt(bo)}\t#{nguon}"
    end
    out << ''
    out << 'Tổng theo chữ cái (mỗi tên 1 lần, lấy bản lớn nhất)'
    gop.keys.reject { |n| n.start_with?('?') }.group_by { |n| n[0] }.sort.each do |ch, ns|
      out << "Tường #{ch}\t#{fmt(ns.inject(0.0) { |s, n| s + gop[n][:max] })}"
    end
    out << ''
    out << "Đã duyệt #{st[:seen]} group/component, nhận #{walls.size} tường#{dp ? ' (CÁCH DỰ PHÒNG: mọi tấm mỏng, kiểm lại)' : ''}."
    unless rows.select { |r| r[0].start_with?('?') }.empty?
      out << 'Tường chưa đọc được tên (chữ 3D). Bảng đối chiếu: tên | group | definition | group con | tâm x,y,z (m)'
      rows.select { |r| r[0].start_with?('?') }.each do |r|
        inst = r[8]
        w = r[9]
        kids = ents(inst).select { |c| container?(c) }.first(6).map { |c| "#{c.name.inspect}/#{c.is_a?(Sketchup::ComponentInstance) ? c.definition.name.inspect : '-'}" }.join(' ; ')
        c = w * inst.definition.bounds.center
        out << "#{r[0]}\t#{inst.name.inspect}\t#{inst.definition.name.inspect}\t#{kids}\t#{[c.x, c.y, c.z].map { |v| format('%.1f', v * 0.0254) }.join(', ')}"
      end
    end
    out << ''
    out << 'Đã bỏ qua (nhóm cấp ngoài cùng, tối đa 60):'
    st[:bo].first(60).each { |b| out << "#{b[0].inspect}\t#{b[2]}" }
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
    UI.messagebox("Đã ghi diện tích vào #{rows.size} tường (#{gop.size} tên).\n#{hinh}\nBảng đã chép vào clipboard và lưu ở:\n#{path}#{loi.empty? ? '' : "\n\nCảnh báo: #{loi.size} (xem Ruby Console)"}")
  end
end

PhucDienTichTuong.run
