# encoding: UTF-8
# Mặt bằng MỚI của Nhi (file CHUẨN_BỊ_FILE_IN_3D_NHIasasasdsad.dae, 10/12/2026): (1) SỬA KHUNG LÔ BIỆT THỰ cho khớp nhà 3D; (2) DỰNG LẠI bình khối chung cư từ CAD mới.
# HOÁN ĐỔI TẦNG (Phúc 10/12 12:49): CHỌN ĐÚNG 2 khối chung cư rồi chạy file -> hai khối đổi số tầng cho nhau, giữ nguyên chỗ/hướng.
# Cách dùng: thả file vào tool "Chạy file .rb" (không cần chọn gì). Hỏi 2 lần (Có/Không). Ctrl+Z hoàn tác; chạy lại thì khối cũ bị ẨN, không xoá.
# [File] Toạ độ mét hệ mô hình, nền z = 0; 80 lô "lô_bt_2" ghép 1-1 với 80 biệt thự 3D (sai số 0,002 m); CAD chung cư tách bằng polygonize.
# [Claude, SUY LUẬN] Số tầng: tầng tối đa là số hồng Nhi ghi trên mặt bằng (Phúc: "tầng max cho cái cục đó"), Claude ĐỌC TỪ ẢNH nên nhiều số CÓ THỂ SAI
#   -> sửa trong bảng DON_NGUYEN (cột 4 = tầng max, cột 5 = tầng dựng). Luật bậc thang: tầng ở = max(5, cap - 1 - 3 x số bậc 70 m tính từ khối ngoài nhất của lô).
# [Phúc 10/12 12:37] Số tầng max Nhi ghi TÍNH CẢ TẦNG TRỆT: tầng ở tối đa = số ghi - 1 (cap 15 -> trệt + 14 tầng ở). Cột 4 = số Nhi ghi, cột 5 = tầng Ở dựng.
# ĐÁNH DẤU (Phúc 10/12 12:40): gờ sàn của tầng 5, 10, 15... (đếm cả trệt, trệt = tầng 1) tô ĐỎ, nhô và dày hơn gờ thường.
# [Phúc 10/12 13:06] PHƯƠNG ÁN CỦA PHÚC (file CHUẨN_BỊ_FILE_IN_3D_NHI-0.dae, đo từ độ cao thật) + 2 luật: tối thiểu 7 tầng GỒM trệt (= 6 tầng ở); 2 khối kề nhau lệch tối đa 3 tầng.
# [Phúc 10/12 13:26] Mọi đơn nguyên = bản copy y chang 1 module có HỐC; không lấp hốc. Diện tích: 420 / 305 / 280 m2 theo 3 khuôn.
# Cao: trệt 4 m, tầng ở 3,3 m; hộ = tầng ở x 4 (đơn nguyên), x 8 (ellipse, giả định). Đơn nguyên có tên L<lô>-<mã CAD>.
# v2 (10/12 12:30, Phúc chê): mỗi đơn nguyên = BẢN COPY xoay/lật của 1 khuôn chuẩn (3 khuôn: 420 m2, đầu cung 305, đầu cung 280), KHUÔN GIỮ NGUYÊN HỐC (2 hốc/đơn nguyên) như mặt bằng CAD [Phúc 10/12 13:26]; bỏ tam giác thừa L2-43 (mảnh CAD dư ở góc).
# CHƯA chạy trên SketchUp thật; hình học đã thử ngoài SketchUp. shortcut: không tách tầng/lô gờ hành lang nối ellipse (CAD mới khác).
module PhucBinhKhoiNhiMoi   # BẢN RÚT GỌN cho tool HoanDoiTang (bỏ dữ liệu mặt bằng). Sửa khối thì sửa file gốc trong KienThucKienTruc rồi chép lại.
  M = 39.37007874015748 unless defined?(M)
  H0 = 4.0; HF = 3.3
  GO_NHO = 0.5; GO_DAY = 0.5   # gờ nhô 0,5 m ở mép ngoài (Phúc 10/12 13:31: in PDF phải 500); ở hốc hẹp gờ thụt vào trong (HOC_THUT)
  HOC_XET = 2.0; HOC_THUT = 0.25   # [Phúc 10/12 13:35] hốc rộng < HOC_XET (m): gờ THỤT VÀO trong diện tích khối 0,25 m (không nhô ra) -> hốc giữ nguyên bề rộng CAD + 0,5 m
  PHIEN_BAN = 'v12'
  LAN_CAN_CAO = 1.2; LAN_CAN_DAY = 0.45
  KT_CAO = 3.5; KT_NHO = 0.5; KT_SAN = 0.35; KT_DON_NGUYEN = [8.0, 9.0]
  # [nhãn, vòng ngoài (m), góc cạnh dài (rad), tầng max Nhi ghi, tầng dựng]
  DON_NGUYEN = []
  # [tâm x, tâm y, bán trục dài, bán trục ngắn, góc, tầng max Nhi ghi (= tầng dựng), nhãn]
  ELLIPSE = []
  # [gốc x, gốc y của component lô biệt thự (m, hệ thế giới), dx, dy cần dịch (m)] - 80 lô
  BT_LO = []
  TOI_THIEU = 2158

  module Geo
    def self.area2(p) s = 0.0; p.each_with_index { |a, i| b = p[(i + 1) % p.size]; s += a[0] * b[1] - b[0] * a[1] }; s / 2.0 end
    def self.clean(p, tol = 0.02)
      q = []
      p.each { |a| q << a if q.empty? || Math.hypot(a[0] - q[-1][0], a[1] - q[-1][1]) > tol }
      q.pop while q.size > 1 && Math.hypot(q[0][0] - q[-1][0], q[0][1] - q[-1][1]) <= tol
      q
    end
    # dịch cạnh ra ngoài d (d<0: vào trong), nối góc kiểu mitre, giới hạn 3 lần d
    def self.offset(p, d)
      p = clean(p); n = p.size; return p if n < 3
      sg = area2(p) > 0 ? 1.0 : -1.0
      out = []
      n.times do |i|
        a = p[(i - 1) % n]; b = p[i]; c = p[(i + 1) % n]
        e1 = [b[0] - a[0], b[1] - a[1]]; l1 = Math.hypot(*e1); e2 = [c[0] - b[0], c[1] - b[1]]; l2 = Math.hypot(*e2)
        n1 = [sg * e1[1] / l1, -sg * e1[0] / l1]; n2 = [sg * e2[1] / l2, -sg * e2[0] / l2]
        k = 1.0 + n1[0] * n2[0] + n1[1] * n2[1]; k = 0.3 if k < 0.3
        out << [b[0] + (n1[0] + n2[0]) / k * d, b[1] + (n1[1] + n2[1]) / k * d]
      end
      out
    end

    # độ nhô gờ cho TỪNG CẠNH: bắn tia từ giữa cạnh ra ngoài; chạm cạnh đối diện trong HOC_XET m (= cạnh của hốc hẹp, rộng w)
    # thì gờ THỤT vào -HOC_THUT (ds âm) để hốc không bị hẹp; còn lại nhô GO_NHO.
    def self.go_dists(p)
      p = clean(p); n = p.size; sg = area2(p) > 0 ? 1.0 : -1.0
      (0...n).map do |i|
        a = p[i]; b = p[(i + 1) % n]; e = [b[0] - a[0], b[1] - a[1]]; l = Math.hypot(*e); next GO_NHO if l < 1e-6
        nx = sg * e[1] / l; ny = -sg * e[0] / l; mx = (a[0] + b[0]) / 2.0; my = (a[1] + b[1]) / 2.0
        tmin = nil
        n.times do |j|
          next if j == i
          c = p[j]; d = p[(j + 1) % n]; ex = d[0] - c[0]; ey = d[1] - c[1]
          den = nx * ey - ny * ex; next if den.abs < 1e-9
          t = ((c[0] - mx) * ey - (c[1] - my) * ex) / den
          u = ((c[0] - mx) * ny - (c[1] - my) * nx) / den
          tmin = t if t > 0.02 && u >= 0 && u <= 1 && (tmin.nil? || t < tmin)
        end
        tmin && tmin < HOC_XET ? -HOC_THUT : GO_NHO
      end
    end

    # offset với độ nhô khác nhau mỗi cạnh (ds[i] cho cạnh p[i] -> p[i+1]); nối góc bằng giao 2 đường song song
    def self.offset_var(p, ds)
      p = clean(p); n = p.size; return p if n < 3
      sg = area2(p) > 0 ? 1.0 : -1.0
      nr = (0...n).map { |i| a = p[i]; b = p[(i + 1) % n]; e = [b[0] - a[0], b[1] - a[1]]; l = Math.hypot(*e); [sg * e[1] / l, -sg * e[0] / l] }
      (0...n).map do |i|
        b = p[i]; k = (i - 1) % n; n1 = nr[k]; n2 = nr[i]; d1 = ds[k]; d2 = ds[i]
        det = n1[0] * n2[1] - n1[1] * n2[0]
        if det.abs < 0.05
          [b[0] + n1[0] * d1, b[1] + n1[1] * d1]
        else
          r1 = n1[0] * b[0] + n1[1] * b[1] + d1; r2 = n2[0] * b[0] + n2[1] * b[1] + d2
          x = (r1 * n2[1] - r2 * n1[1]) / det; y = (n1[0] * r2 - n2[0] * r1) / det
          lim = 3.0 * [d1.abs, d2.abs].max + 0.01; dx = x - b[0]; dy = y - b[1]; m = Math.hypot(dx, dy)
          m > lim && m > 0 ? [b[0] + dx / m * lim, b[1] + dy / m * lim] : [x, y]
        end
      end
    end
    def self.centroid(p)
      a = area2(p); cx = 0.0; cy = 0.0
      p.each_with_index { |s, i| t = p[(i + 1) % p.size]; f = s[0] * t[1] - t[0] * s[1]; cx += (s[0] + t[0]) * f; cy += (s[1] + t[1]) * f }
      [cx / (6 * a), cy / (6 * a)]
    end
    def self.scale_about(p, c, s) p.map { |x, y| [c[0] + (x - c[0]) * s, c[1] + (y - c[1]) * s] } end
    # hộp w x d quay theo góc ang quanh tâm c
    def self.box(c, w, d, ang)
      ca = Math.cos(ang); sa = Math.sin(ang)
      [[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]].map { |x, y| [c[0] + x * ca - y * sa, c[1] + x * sa + y * ca] }
    end
    def self.hull(pts)
      p = pts.sort.uniq; return p if p.size < 3
      cr = ->(o, a, b) { (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0]) }
      lo = []; p.each { |q| lo.pop while lo.size >= 2 && cr.call(lo[-2], lo[-1], q) <= 0; lo << q }
      up = []; p.reverse_each { |q| up.pop while up.size >= 2 && cr.call(up[-2], up[-1], q) <= 0; up << q }
      lo[0...-1] + up[0...-1]
    end
    def self.inside?(pt, poly)
      ins = false; j = poly.size - 1
      poly.each_with_index { |a, i| b = poly[j]; ins = !ins if ((a[1] > pt[1]) != (b[1] > pt[1])) && (pt[0] < (b[0] - a[0]) * (pt[1] - a[1]) / (b[1] - a[1]) + a[0]); j = i }
      ins
    end
  end

  def self.add_poly(ents, loop2, z)
    ents.add_face(loop2.map { |x, y| Geom::Point3d.new(x * M, y * M, z * M) })
  end

  def self.prism(ents, loop2, z0, z1)
    f = add_poly(ents, loop2, z0); return nil unless f
    f.reverse! if f.normal.z < 0
    f.pushpull((z1 - z0) * M); f
  end

  def self.vanh(ents, ngoai, trong, z0, z1)
    fo = add_poly(ents, ngoai, z0); return unless fo
    fi = add_poly(ents, trong, z0)
    fi.erase! if fi && fi.valid?
    fo = ents.grep(Sketchup::Face).find { |f| f.valid? && f.normal.z.abs > 0.9 && (f.bounds.min.z - z0 * M).abs < 0.01 && f.loops.size > 1 }
    return unless fo
    fo.reverse! if fo.normal.z < 0
    fo.pushpull((z1 - z0) * M)
  end

  def self.dung(model, lp, kind, ang, nfloor, nhan, mats)
    lp = Geo.clean(lp); return nil if lp.size < 3
    top = H0 + nfloor * HF
    g = model.active_entities.add_group
    g.name = "CCNhi #{nhan} #{nfloor} tầng"
    g.set_attribute('PhucBinhKhoiNhiMoi', 'ok', true)
    g.set_attribute('PhucBinhKhoiNhiMoi', 'nf', nfloor); g.set_attribute('PhucBinhKhoiNhiMoi', 'kind', kind.to_s)
    g.set_attribute('PhucBinhKhoiNhiMoi', 'ang', ang.to_f); g.set_attribute('PhucBinhKhoiNhiMoi', 'nhan', nhan.to_s)
    g.set_attribute('PhucBinhKhoiNhiMoi', 'lp', lp.map { |x, y| "#{x},#{y}" }.join(';'))
    e = g.entities
    sub = lambda { |ten| x = e.add_group; x.name = ten; x.entities }
    prism(sub.call('thân'), lp, 0, top)
    eg = sub.call('gờ sàn')
    ds = Geo.go_dists(lp)   # độ nhô từng cạnh: 0,5 m, hốc hẹp thì ít hơn để còn khe hở
    (0..nfloor).each do |k|
      z = H0 + k * HF
      if (k + 1) % 5 == 0   # ĐÁNH DẤU: tầng thứ 5, 10, 15... (đếm cả trệt) = gờ sàn ĐỎ, nhô hơn + dày hơn
        mg = sub.call("gờ ĐỎ tầng #{k + 1}"); zt = (k == nfloor) ? z - 0.03 : z   # tầng trên cùng: hạ 3 cm để không trùng mặt mái (hết vệt đỏ gạch)
        prism(mg, Geo.offset_var(lp, ds), zt - GO_DAY - 0.2, zt)
        mg.grep(Sketchup::Face).each { |f| f.material = mats[:do]; f.back_material = mats[:do] }
      else
        prism(eg, Geo.offset_var(lp, ds), z - GO_DAY, z)
      end
    end
    vanh(sub.call('lan can mái'), lp, Geo.offset(lp, -LAN_CAN_DAY), top, top + LAN_CAN_CAO)
    c = Geo.centroid(lp)
    kt = kind == :ellipse ? Geo.scale_about(lp, c, 0.3) : Geo.box(c, KT_DON_NGUYEN[0], KT_DON_NGUYEN[1], ang)
    if Geo.inside?(c, lp)
      tg = e.add_group; tg.name = 'khối kỹ thuật mái'
      prism(tg.entities, kt, top, top + KT_CAO)
      prism(tg.entities, Geo.offset(kt, KT_NHO), top + KT_CAO, top + KT_CAO + KT_SAN)
      tg.entities.grep(Sketchup::Face).each { |f| f.material = mats[:kt] }
    end
    g
  end

  # sàn có lỗ: mặt ngoài trừ các ellipse (lỗ), dày z0..z1
  def self.san_lo(ents, ngoai, lo, z0, z1)
    fo = add_poly(ents, ngoai, z0); return unless fo
    lo.each { |l| fi = add_poly(ents, l, z0); fi.erase! if fi && fi.valid? }
    fo = ents.grep(Sketchup::Face).find { |f| f.valid? && f.normal.z.abs > 0.9 && (f.bounds.min.z - z0 * M).abs < 0.01 && f.loops.size > 1 }
    return unless fo
    fo.reverse! if fo.normal.z < 0
    fo.pushpull((z1 - z0) * M)
  end


  def self.vat_lieu(model)
    k = model.materials['CCNhi kỹ thuật'] || model.materials.add('CCNhi kỹ thuật'); k.color = Sketchup::Color.new(243, 185, 122)
    r = model.materials['CCNhi đỏ đánh dấu tầng'] || model.materials.add('CCNhi đỏ đánh dấu tầng'); r.color = Sketchup::Color.new(220, 30, 30)
    { kt: k, do: r }
  end

  def self.ellipse_loop(cx, cy, a, b, ang, n = 72)
    (0...n).map { |i| t = 2 * Math::PI * i / n; x = a * Math.cos(t); y = b * Math.sin(t); [cx + x * Math.cos(ang) - y * Math.sin(ang), cy + x * Math.sin(ang) + y * Math.cos(ang)] }
  end

  # --- sửa khung lô biệt thự: duyệt cây, tìm instance tên bắt đầu bằng "lô_bt" gần gốc trong bảng, dịch trong hệ cha ---
  def self.sua_lo(model)
    done = 0; used = {}
    walk = lambda do |ents, tr|
      ents.each do |e|
        next unless e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
        t = tr * e.transformation
        nm = (e.respond_to?(:definition) ? e.definition.name : e.name).to_s.downcase
        if nm.start_with?('lô_bt') || nm.start_with?('lo_bt')
          o = t.origin; ox = o.x / M; oy = o.y / M
          k = BT_LO.each_index.min_by { |j| Math.hypot(BT_LO[j][0] - ox, BT_LO[j][1] - oy) }
          r = BT_LO[k]
          if Math.hypot(r[0] - ox, r[1] - oy) < 0.05 && !used[k]
            used[k] = true
            v = Geom::Vector3d.new(r[2] * M, r[3] * M, 0).transform(tr.inverse)   # vector thế giới -> hệ cha
            e.transform!(Geom::Transformation.translation(v)); done += 1
          end
        else
          walk.call(e.definition.entities, t) if e.respond_to?(:definition) && !nm.start_with?('ccnhi')
          walk.call(e.entities, t) if e.is_a?(Sketchup::Group)
        end
      end
    end
    walk.call(model.entities, Geom::Transformation.new)
    done
  end

  # Đọc mặt bằng/số tầng của 1 khối: ưu tiên thuộc tính đã lưu; khối dựng bằng bản cũ thì đọc từ nhóm "thân" (mặt đáy) + tên "CCNhi <nhãn> <n> tầng".
  # [Claude, SUY LUẬN] khối cũ: kind = ellipse nếu nhãn bắt đầu bằng E; góc khối kỹ thuật = cạnh dài nhất của bao lồi (chỉ ảnh hưởng hướng ô cam).
  def self.doc_khoi(g)
    at = lambda { |k| g.get_attribute('PhucBinhKhoiNhiMoi', k) }
    if at.call('lp')
      return [at.call('lp').split(';').map { |t| t.split(',').map(&:to_f) }, at.call('kind').to_sym, at.call('ang'), at.call('nf'), at.call('nhan')]
    end
    m = g.name.to_s.match(/\ACCNhi (\S+) (\d+) tầng/) or return nil
    than = g.entities.grep(Sketchup::Group).find { |x| x.name == 'thân' } or return nil
    fs = than.entities.grep(Sketchup::Face).select { |f| f.normal.z.abs > 0.9 }
    f = fs.min_by { |x| x.bounds.min.z } or return nil
    tr = g.transformation * than.transformation
    lp = Geo.clean(f.outer_loop.vertices.map { |v| q = v.position.transform(tr); [q.x / M, q.y / M] })
    h = Geo.hull(lp); ang = 0.0; best = 0.0
    h.each_with_index { |p0, i| p1 = h[(i + 1) % h.size]; l = Math.hypot(p1[0] - p0[0], p1[1] - p0[1]); (best = l; ang = Math.atan2(p1[1] - p0[1], p1[0] - p0[0])) if l > best }
    [lp, m[1].start_with?('E') ? :ellipse : :sega, ang, m[2].to_i, m[1]]
  end

  # DỌN: xoá hẳn các khối chung cư đang ẨN (do dựng lại hoặc hoán đổi) cho nhẹ file. Hỏi xác nhận; Ctrl+Z hoàn tác được.
  # Chỉ đụng group cấp ngoài cùng tên bắt đầu "CCNhi " + đang ẩn + có dấu của file này; khối đang hiện không bị đụng.
  def self.don_khoi_an(model)
    gs = model.active_entities.grep(Sketchup::Group).select do |g|
      g.hidden? && g.name.to_s.start_with?('CCNhi ') && (g.attribute_dictionary('PhucBinhKhoiNhiMoi') || g.attribute_dictionary('PhucBinhKhoiNhi'))
    end
    return UI.messagebox('Không có khối chung cư nào đang ẩn để xoá.') if gs.empty?
    return unless UI.messagebox("XOÁ HẲN #{gs.size} khối chung cư đang ẨN (khối đang hiện giữ nguyên)?\nCó thể Ctrl+Z ngay sau đó; nên lưu file trước.", MB_YESNO) == IDYES
    model.start_operation('Xoá khối chung cư đã ẩn', true)
    begin
      gs.each { |g| g.erase! if g.valid? }
      model.definitions.purge_unused
      model.commit_operation
      UI.messagebox("Đã xoá #{gs.size} khối ẩn và dọn định nghĩa không dùng.")
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, chưa xoá gì: #{ex.message}")
    end
  end

  # HOÁN ĐỔI TẦNG giữa 2 khối đang chọn: mỗi khối GIỮ NGUYÊN mặt bằng, vị trí, hướng; chỉ đổi số tầng cho nhau (khối cũ bị ẨN, không xoá).
  def self.hoan_doi(model, gs)
    a, b = gs
    ds = gs.map { |g| doc_khoi(g) }
    return UI.messagebox('Không đọc được mặt bằng của khối chọn (không có nhóm "thân"). Chạy file này 1 lần để dựng lại.') if ds.any?(&:nil?)
    pa, ka, aa, na, la = ds[0]; pb, kb, ab, nb, lb = ds[1]
    return UI.messagebox("Hai khối cùng #{na} tầng, không cần đổi.") if na == nb
    model.start_operation('Hoán đổi tầng 2 khối', true)
    begin
      mats = vat_lieu(model)
      dung(model, pa, ka, aa, nb, la, mats)
      dung(model, pb, kb, ab, na, lb, mats)
      gs.each { |g| g.set_attribute('PhucBinhKhoiNhiMoi', 'ok', false); g.set_attribute('PhucBinhKhoiNhi', 'ok', false); g.hidden = true }
      model.commit_operation
      msg = "Đã đổi: #{la} #{na} -> #{nb} tầng; #{lb} #{nb} -> #{na} tầng. Khối cũ bị ẩn."
      puts msg; UI.messagebox(msg)
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, chưa đổi gì: #{ex.message}")
    end
  end

  def self.run
    model = Sketchup.active_model
    sel = model.selection.grep(Sketchup::Group).select { |g| (g.get_attribute('PhucBinhKhoiNhiMoi', 'ok') || g.get_attribute('PhucBinhKhoiNhi', 'ok')) && !g.hidden? }
    return hoan_doi(model, sel) if sel.size == 2 && model.selection.size == 2   # chọn đúng 2 khối rồi chạy file = hoán đổi tầng
    return don_khoi_an(model) if model.selection.empty?
    return UI.messagebox('Chọn ĐÚNG 2 khối chung cư để hoán đổi tầng. (Không chọn gì rồi bấm = xoá các khối đã ẩn.)')
    lo = UI.messagebox("1) Sửa khung 80 lô biệt thự cho khớp nhà 3D?\n(Dịch từng lô ~0,15 m; nhà giữ nguyên.)", MB_YESNO) == IDYES
    cc = UI.messagebox("2) Dựng lại bình khối chung cư theo CAD mới (40 đơn nguyên + 3 ellipse, tầng = bảng DON_NGUYEN)?", MB_YESNO) == IDYES
    return unless lo || cc
    model.start_operation('Mặt bằng mới Nhi', true)
    begin
      nlo = lo ? sua_lo(model) : 0
      n = 0; hoc = 0; ho = 0
      if cc
        model.active_entities.grep(Sketchup::Group).each { |g| (g.hidden = true; hoc += 1) if (g.get_attribute('PhucBinhKhoiNhi', 'ok') || g.get_attribute('PhucBinhKhoiNhiMoi', 'ok')) && !g.hidden? }
        mats = vat_lieu(model)
        DON_NGUYEN.each { |nh, lp, ang, _cap, f| (n += 1; ho += f * 4) if dung(model, lp, :sega, ang, f, nh, mats) }
        ELLIPSE.each { |cx, cy, a, b, ang, f, nh| (n += 1; ho += f * 8) if dung(model, ellipse_loop(cx, cy, a, b, ang), :ellipse, ang, f, nh, mats) }
      end
      model.commit_operation
      msg = "[#{PHIEN_BAN}] Đã sửa #{nlo}/80 lô biệt thự. Dựng #{n} khối chung cư, tổng #{ho} hộ (cần >= #{TOI_THIEU})."
      msg += " Đã ẩn #{hoc} nhóm cũ." if hoc > 0
      msg += " THIẾU hộ!" if cc && ho < TOI_THIEU
      puts msg; Sketchup.status_text = msg
      UI.messagebox(msg + "\nNhấn Zoom Extents nếu chưa thấy.")
    rescue StandardError => ex
      model.abort_operation
      UI.messagebox("Lỗi, chưa đổi gì: #{ex.message}")
    end
  end

  # tự kiểm ngoài SketchUp: ruby file.rb -> in số hộ
  def self.tu_kiem
    ho = DON_NGUYEN.sum { |x| x[4] * 4 } + ELLIPSE.sum { |x| x[5] * 8 }
    puts "đơn nguyên #{DON_NGUYEN.size}, ellipse #{ELLIPSE.size}, lô BT #{BT_LO.size}, tổng #{ho} hộ"
  end

  if defined?(Sketchup) && defined?(UI) then run else tu_kiem end
end
