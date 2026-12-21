# encoding: UTF-8
# LENH: Ghi diện tích tường bằng CHỮ 3D dưới chữ tên (v3, 2026-12-21)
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
# Chữ tên 3D không đọc được thành chữ: tên trong bảng báo cáo lấy từ tên group nếu có, không thì "?1, ?2..." kèm toạ độ.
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
    tong = info.inject(0.0) { |t, i| t + i[2] }
    { day: day, deu: deu, n0: n0, pos: sp, neg: sn, bo: tong - sp - sn, area: [sp, sn].max, faces: info.size }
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
      if det < 0
        xa.reverse!
        zbase = bb.max.z
      end
      base = w * Geom::Point3d.new(mx, bb.min.y, zbase)
      [base, xa, ya, xa.cross(ya), ey, 'theo trục chữ tên']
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
    chua = st[:tuong].select { |w| w[2].nil? }
    chua.sort_by! do |w|
      c = w[1] * w[0].definition.bounds.center
      [(c.x * 0.0254).round(0), (c.y * 0.0254).round(1)]
    end
    chua.each_with_index do |w, i|
      w[2] = "?#{i + 1}"
      w[3] = 'chữ 3D (không đọc được)'
    end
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
        rows << [name, m[:pos], m[:neg], m[:area], m[:bo], m[:day], m[:deu], nguon, inst, world, gc]
      end
      model.commit_operation
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
      return
    end
    walls.each_with_index { |w, i| loi << "#{w[2]}: HÌNH BỊ ĐỔI" if full_sig(w[0]) != truoc[i] }

    out = ["Tên\tMặt 1 (m2)\tMặt 2 (m2)\tLấy (m2)\tDày (mm)\tMặt cạnh/mỏng BỎ QUA (m2)\tNguồn tên\tKhung chữ"]
    gop = {}
    rows.each do |n, a, b, c, bo, day, deu, nguon, _inst, _w, gc|
      g = (gop[n] ||= { sl: 0, max: 0.0 })
      g[:sl] += 1
      g[:max] = [g[:max], c].max
      out << "#{n}\t#{fmt(a)}\t#{fmt(b)}\t#{fmt(c)}\t#{day ? (day * 1000).round.to_s + (deu ? '' : ' (không đều)') : 'không đo được'}\t#{fmt(bo)}\t#{nguon}\t#{gc}"
    end
    out << ''
    out << 'Tổng theo chữ cái (mỗi tên 1 lần, lấy bản lớn nhất)'
    gop.keys.reject { |n| n.start_with?('?') }.group_by { |n| n[0] }.sort.each do |ch, ns|
      out << "Tường #{ch}\t#{fmt(ns.inject(0.0) { |s, n| s + gop[n][:max] })}"
    end
    out << ''
    out << "Đã duyệt #{st[:seen]} group/component, nhận #{walls.size} tấm tường trong suốt có chữ tên (bỏ: #{st[:thieu_chu]} tấm trong suốt thiếu chữ tên, #{st[:dac]} tấm không trong suốt)."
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

PhucDienTichTuong.run
