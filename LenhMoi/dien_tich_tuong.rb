# encoding: UTF-8
# LENH: Ghi diện tích từng tường (chữ nằm BÊN TRONG group tường, không sửa hình)
# Chạy: tool "Chạy file .rb" (thả file vào) hoặc bảng "Chạy lệnh mới của Claude". Ctrl+Z = 1 bước trả lại.
# Không cần chọn gì, không cần chạy lệnh khác trước.
#
# Cách làm (Phúc chốt 2026-12-21: TƯỜNG CÔNG TRÌNH TUYỆT ĐỐI KHÔNG ĐƯỢC ĐỤNG VÀO):
#  1. Tự tìm mọi group/component có TÊN dạng A, A1, A2, B... "Tường C3" (mọi cấp, cả bản tách ra lẫn bản đúng vị trí).
#     Không thấy tên kiểu đó thì dự phòng: tấm mỏng (dày <= 0,6 m, rộng >= 1 m), tên ghi "?".
#  2. Chỉ lấy MẶT TƯỜNG CHÍNH; mặt cạnh dày/mặt mỏng ở mép/đáy (vuông góc mặt chính, như miếng Phúc gạch X) bị BỎ QUA, không xoá, và ghi diện tích bỏ qua vào bảng.
#     Diện tích = diện tích MẶT TƯỜNG (tổng các mặt cùng hướng). Tường có 2 mặt chênh nhau thì lấy mặt LỚN HƠN (dự trù hao hụt).
#     Độ dày = khoảng cách hai mặt chính: ghi cạnh diện tích VÀ vẽ Dimension (như ô "200 mm") trong group chú thích; hai mặt lệch hơn 2 mm thì ghi "không đều".
#  3. Tool CHỈ ĐỌC tường (không mở sửa, không make_unique, không đổi vị trí). Chữ "9,92 m²" nằm NGOÀI, trong MỘT group riêng
#     "Chú thích diện tích tường" (tag riêng cùng tên), đặt sát mặt lớn của từng tường. Xoá = xoá group đó. Một bước Ctrl+Z.
#  4. Có kiểm: trước và sau so từng tường: số mặt, số cạnh, tổng diện tích, vị trí (transformation), hộp bao. Khác thì báo.
#  5. Xuất bảng TSV (tên, mặt 1, mặt 2, diện tích lấy, số bản) + tổng theo chữ cái vào Documents/DienTichTuong_<giờ>.txt để dán Google Sheet.
# shortcut: tâm chữ = trọng tâm mặt lớn nhất (tường chữ L có thể rơi vào chỗ khuyết); chữ không đi theo nếu sau này dời tường;
#           tường lồng nhiều cấp chỉ tính mặt nằm trong tường; chưa thử trên SketchUp thật.
module PhucDienTichTuong
  TAG = 'PhucDienTich'.freeze
  M2 = 0.0254 * 0.0254

  def self.re_name
    /\A\s*(?:t.{1,3}ng\s+)?([A-Z])\s*[-_. ]?\s*(\d*)\s*(?:[^A-Za-z0-9].*)?\z/i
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

  def self.dai_nho_nhat(e)
    [e.bounds.width, e.bounds.height, e.bounds.depth].map { |v| v * 0.0254 }.sort
  end

  # tên ghi bằng group/component con nhỏ hoặc Text ngay trong tường (chữ 3D thường là group con)
  def self.child_label(e)
    ents(e).each do |c|
      if c.is_a?(Sketchup::Text)
        n = ten_chuan(c.text)
        return n if n
      elsif container?(c) && dai_nho_nhat(c)[2] <= 1.0
        n = ten_chuan(part_name(c))
        return n if n
      end
    end
    nil
  end

  # tìm tường theo tên: [[instance, world_transformation, tên chuẩn "A1", nguồn tên]]
  def self.find_named(entities, tr, out, depth = 0)
    entities.each do |e|
      next unless container?(e)
      t = tr * e.transformation
      n = ten_chuan(part_name(e))
      src = 'tên group'
      if n.nil? && dai_nho_nhat(e)[0] <= 0.6
        n = child_label(e)
        src = 'tên chữ bên trong'
      end
      if n
        out << [e, t, n, src]
      elsif depth < 6
        find_named(ents(e), t, out, depth + 1)
      end
    end
    out
  end

  # dự phòng: tấm mỏng ở cấp ngoài cùng
  def self.find_slabs(entities)
    out = []
    n = 0
    entities.each do |e|
      next unless container?(e) && e.visible?
      bb = e.bounds
      d = [bb.width, bb.height, bb.depth].map { |v| v * 0.0254 }.sort
      next unless d[0] <= 0.6 && d[1] >= 1.0 && d[1] * d[2] <= 80
      n += 1
      out << [e, e.transformation, "?#{n}", 'hình tấm mỏng']
    end
    out
  end

  # mọi mặt trong tường: [[face, T_trong_tường]]
  def self.faces_of(entities, tr, out = [], depth = 0)
    entities.each do |e|
      if e.is_a?(Sketchup::Face)
        out << [e, tr]
      elsif container?(e) && depth < 6
        faces_of(ents(e), tr * e.transformation, out, depth + 1)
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
    [geo_sig(ents(inst)), inst.transformation.to_a.map { |v| v.round(5) }, [bb.min.to_a, bb.max.to_a].flatten.map { |v| v.round(4) }, inst.definition.entities.size]
  end

  # trả {pos:, neg:, face:, local_pt:, normal_local:, n_faces:} hoặc nil
  def self.measure(inst, world)
    list = faces_of(ents(inst), Geom::Transformation.new)
    return nil if list.empty?
    best = nil
    info = list.map do |f, tr|
      w = world * tr
      n = f.normal.transform(w)
      n.normalize! if n.length > 0
      [f, tr, f.area(w) * M2, n]
    end
    info.each { |i| best = i if best.nil? || i[2] > best[2] }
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
    big_ref = lambda { |set| set.select { |i| i[2] >= 0.05 * best[2] } }
    op = big_ref.call(pos).map(&off)
    on = big_ref.call(neg).map(&off)
    day = nil
    deu = true
    if !op.empty? && !on.empty?
      day = (off.call(pos.max_by { |i| i[2] }) - off.call(neg.max_by { |i| i[2] })).abs
      deu = (op.max - op.min) < 0.002 && (on.max - on.min) < 0.002
    end
    big = side.max_by { |i| i[2] }
    f, tr = big[0], big[1]
    # trọng tâm theo diện tích trong toạ độ cục bộ của tường
    mesh = f.mesh
    cx = cy = cz = at = 0.0
    (1..mesh.polygons.size).each do |k|
      ids = mesh.polygons[k - 1].map(&:abs)
      p0, p1, p2 = ids.first(3).map { |i| mesh.point_at(i) }
      ar = (p1 - p0).cross(p2 - p0).length / 2.0
      cx += ar * (p0.x + p1.x + p2.x) / 3.0
      cy += ar * (p0.y + p1.y + p2.y) / 3.0
      cz += ar * (p0.z + p1.z + p2.z) / 3.0
      at += ar
    end
    return nil if at <= 0
    pt = tr * Geom::Point3d.new(cx / at, cy / at, cz / at)
    nl = f.normal.transform(tr)
    nl.normalize! if nl.length > 0
    bo = info.inject(0.0) { |t, i| t + i[2] } - sp - sn
    { day: day, deu: deu, n0: n0, huong: (side.equal?(pos) ? -1 : 1), vtx: (tr * f.vertices.first.position), pos: sp, neg: sn, bo: bo, area: [sp, sn].max, pt: pt, nrm: nl, faces: info.size }
  end

  def self.day_txt(m)
    return '' if m[:day].nil?
    " · dày #{(m[:day] * 1000).round} mm#{m[:deu] ? '' : ' (không đều)'}"
  end

  # Dimension độ dày: từ một đỉnh của mặt chính sang mặt đối diện (nằm trong group chú thích, không đụng tường)
  def self.ghi_dim(gr, world, m)
    return if m[:day].nil? || m[:day] < 0.001
    a = world * m[:vtx]
    v = m[:n0].clone
    v.length = m[:day] / 0.0254 * m[:huong].abs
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

  def self.run
    model = Sketchup.active_model
    walls = find_named(model.entities, Geom::Transformation.new, [])
    dung_du_phong = false
    if walls.empty?
      walls = find_slabs(model.entities)
      dung_du_phong = true
    end
    if walls.empty?
      UI.messagebox("Không thấy group/component nào tên kiểu A, A1, B2, \"Tường C\"...\nvà cũng không thấy tấm tường mỏng. Đặt tên group tường theo ký hiệu (A1, A2, B...) rồi chạy lại.")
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
        walls.each_with_index do |(inst, world, name, _src), i|
          Sketchup.status_text = "Diện tích tường #{i + 1}/#{walls.size}: #{name}"
          m = measure(inst, world)
          if m.nil?
            loi << "#{name}: không có mặt nào"
            next
          end
          pw = world * m[:pt]
          nw = m[:nrm].transform(world)
          nw.normalize! if nw.length > 0
          gr.entities.add_text("#{name}: #{fmt(m[:area])} m²#{day_txt(m)}", pw.offset(nw, 0.5))
          ghi_dim(gr, world, m)
          rows << [name, m[:pos], m[:neg], m[:area], m[:bo], m[:day], m[:deu]]
        end
      end
      model.commit_operation
    rescue => ex
      model.abort_operation
      UI.messagebox("Lỗi, đã trả lại như cũ: #{ex.message}")
      return
    end
    walls.each_with_index { |w, i| loi << "#{w[2]}: HÌNH BỊ ĐỔI" if full_sig(w[0]) != truoc[i] }

    if xoa
      UI.messagebox("Đã xoá chú thích diện tích. Tường không đụng tới.")
      return
    end

    gop = {}
    rows.each do |n, a, b, c, bo, day, deu|
      g = (gop[n] ||= { sl: 0, max: 0.0, min: 1e9, a: 0.0, b: 0.0, bo: 0.0 })
      g[:bo] = [g[:bo], bo].max
      g[:day] = day if day && (g[:day].nil? || day > g[:day])
      g[:deu] = false unless deu
      g[:sl] += 1
      g[:max] = [g[:max], c].max
      g[:min] = [g[:min], c].min
      g[:a] = [g[:a], a].max
      g[:b] = [g[:b], b].max
    end
    out = ["Tên\tMặt 1 (m2)\tMặt 2 (m2)\tLấy (m2)\tSố bản\tDày (mm)\tMặt cạnh/mỏng BỎ QUA (m2)"]
    gop.keys.sort.each do |n|
      g = gop[n]
      lech = g[:min] < g[:max] * 0.99 ? ' (các bản lệch nhau, lấy bản lớn nhất)' : ''
      out << "#{n}\t#{fmt(g[:a])}\t#{fmt(g[:b])}\t#{fmt(g[:max])}\t#{g[:sl]}\t#{g[:day] ? (g[:day] * 1000).round.to_s + (g[:deu] ? '' : ' (không đều)') : 'không đo được'}\t#{fmt(g[:bo])}#{lech}"
    end
    out << ''
    out << "Tổng theo chữ cái (cộng các phần A1, A2... mỗi phần lấy 1 lần)\tm2"
    gop.keys.group_by { |n| n[0] }.sort.each do |ch, ns|
      out << "Tường #{ch}\t#{fmt(ns.inject(0.0) { |s, n| s + gop[n][:max] })}"
    end
    if dung_du_phong
      out << '' << 'Đối chiếu vị trí (tâm x,y,z m) để biết ?n là miếng nào:'
      walls.each do |w|
        c = (w[1] * w[0].transformation.inverse) * w[0].bounds.center
        out << "#{w[2]}\t#{c.to_a.map { |v| format('%.1f', v * 0.0254) }.join(', ')}\tinstance=#{w[0].name.inspect}\tdefinition=#{w[0].definition.name.inspect}"
      end
    end
    out << '' << 'Lưu ý: ' + (dung_du_phong ? 'KHÔNG tìm được tên, đã nhận theo hình tấm mỏng; kiểm lại từng tấm.' : 'nhận theo tên (group hoặc chữ bên trong).')
    out.concat(loi.map { |l| "CẢNH BÁO: #{l}" })

    dir = File.join(Dir.home, 'Documents')
    dir = Dir.tmpdir unless File.directory?(dir)
    path = File.join(dir, "DienTichTuong_#{Time.now.strftime('%Y%m%d_%H%M%S')}.txt")
    begin
      File.open(path, 'w:UTF-8') { |f| f.write("\uFEFF" + out.join("\r\n")) }
    rescue => ex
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
    hinh = loi.any? { |l| l.include?('HÌNH BỊ ĐỔI') } ? 'CÓ CẢNH BÁO HÌNH ĐỔI, xem Ruby Console' : "Tường KHÔNG đổi (so trước/sau: số mặt, cạnh, diện tích, vị trí, hộp bao)"
    UI.messagebox("Đã ghi diện tích vào #{rows.size} tường (#{gop.size} tên).\n#{hinh}\nBảng đã chép vào clipboard và lưu ở:\n#{path}#{loi.empty? ? '' : "\n\nCảnh báo: #{loi.size} (xem Ruby Console)"}")
  end
end

PhucDienTichTuong.run
