# encoding: UTF-8
# @name: Tường gạch cong (mô hình)
# @group: Mô hình
# @desc: Thu nhỏ tường theo tỷ lệ, xếp gạch cong hoặc tròn theo kiểu xây thật (rỗng xen hàng, đan hở, nhiều tầng, dãy vòm, xem trước), đếm viên cần mua.
# @version: 1.8.1
# @date: 2026-12-08
# @icon: grid-3x3
# @module: PhucBoTool::TuongGachCong
require 'json'

load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module TuongGachCong
    DIR = __dir__ unless defined?(DIR)
    PREF = 'PhucTuongGachCong'.freeze unless defined?(PREF)
    @dlg = nil unless defined?(@dlg)
    @busy = false unless defined?(@busy)

    # ---------- tính toán (Ruby thuần, đơn vị mm) ----------
    # Số viên tối đa cắt được từ 1 viên thật (thử 6 hướng đặt)
    def self.yield_per_brick(stock, piece, kerf)
      piece.permutation.map { |pm| (0..2).map { |i| ((stock[i] + kerf) / (pm[i] + kerf) + 1e-6).floor }.inject(:*) }.max
    end

    BONDS = { 'ro' => 'rỗng xen hàng: hàng dọc liền, hàng ngang thưa', 'flemish' => 'xen dài ngắn cùng hàng (Flemish)', 'doc' => 'toàn dọc', '0' => 'toàn ngang',
              '1' => '1 dọc 1 ngang (kiểu Anh)', '3' => '3 dọc 1 ngang', '5' => '5 dọc 1 ngang',
              'dan' => 'đan hở: 2 viên dọc + 1 viên ngang', 'luoi' => 'lưới lỗ vuông một lớp',
              'xoi' => 'dải xoi lỗ thông gió' }.freeze unless defined?(BONDS)

    # các tầng (từ dưới lên): cao, kiểu xây, độ thụt mặt ngoài so với tầng dưới (mm thật)
    def self.tiers_of(p)
      list = p['tiers']
      list = [{ 'h' => p['height'], 'bond' => p['bond'] || '3', 'set' => 0 }] if list.nil? || list.empty?
      thick = p['thick'].to_f
      cum = 0.0
      list.each_with_index.map do |t, i|
        h = t['h'].to_s.tr(',', '.').to_f
        bond = (t['bond'] || '3').to_s
        set = i.zero? ? 0.0 : t['set'].to_s.tr(',', '.').to_f
        raise "Tầng #{i + 1}: chiều cao phải lớn hơn 0." unless h > 0
        raise 'Kiểu xây không hợp lệ.' unless BONDS.key?(bond)
        raise "Tầng #{i + 1}: độ thụt không được âm." if set < 0
        cum += set
        raise "Tầng #{i + 1}: thụt quá nhiều, tường không còn bề dày." if thick - cum <= 0
        { h: h, bond: bond, set: set, cum: cum }
      end
    end

    # dãy vòm nhọn giật cấp ở chân tường (mm thật); nil nếu tắt
    def self.arch_of(p)
      a = p['arch']
      return nil unless a && a['on']
      w, h, sp = %w[w h sp].map { |k| a[k].to_s.tr(',', '.').to_f }
      raise 'Vòm: rộng, cao, khoảng cách phải lớn hơn 0.' unless [w, h, sp].all? { |v| v > 0 }
      raise 'Vòm: khoảng cách tim vòm phải lớn hơn bề rộng vòm.' unless sp > w
      { w: w, h: h, sp: sp }
    end

    # các ô trống [tâm, nửa rộng] của một hàng gạch có cao độ giữa z, trên đoạn tường dài total
    def self.openings(arch, z, total, closed)
      return [] unless arch && z < arch[:h]
      spring = arch[:h] * 0.5
      half = z <= spring ? arch[:w] / 2 : arch[:w] / 2 * (arch[:h] - z) / (arch[:h] - spring)
      n = (total / arch[:sp] + 1e-6).floor
      return [] if n < 1
      sp = closed ? total / n : arch[:sp]
      first = closed ? sp / 2 : (total - n * sp) / 2 + sp / 2
      list = (0...n).map { |i| [first + i * sp, half] }
      list += list.flat_map { |c, h| [[c - total, h], [c + total, h]] } if closed
      list
    end

    # các khoảng đặt viên: bắt đầu ở start, lặp theo period, thân viên dài body; trừ ô trống
    def self.slots(total, closed, start, period, body, count, holes)
      list = []
      if closed
        count.times { |i| a = start + i * period; list << [a, a + body] }
      else
        a = start - period * ((start / period).ceil + 1)
        while a < total - 1e-9
          s0 = [a, 0.0].max
          e0 = [a + body, total].min
          list << [s0, e0] if e0 > s0 + 1e-9
          a += period
        end
      end
      cut_holes(list, holes)
    end

    def self.cut_holes(list, holes)
      holes.each do |c, h|
        next if h <= 0
        list = list.flat_map do |s0, e0|
          next [[s0, e0]] if e0 <= c - h || s0 >= c + h
          [[s0, c - h], [c + h, e0]].select { |x, y| y > x + 1e-9 }
        end
      end
      list
    end

    # kiểu có viên dọc và viên ngang xen nhau trong cùng một hàng
    def self.mixed?(bond)
      %w[flemish dan].include?(bond)
    end

    # kiểu hở: so le theo hàng (không so le theo lớp) để lỗ thông suốt bề dày
    def self.open?(bond)
      %w[dan luoi xoi].include?(bond)
    end

    # bề dày thật sự của một tầng: đan hở dày bằng chiều dài viên, lưới một lớp dày bằng chiều rộng viên
    def self.tier_depth(bond, th, l, w)
      return l if %w[dan ro].include?(bond)
      return w if bond == 'luoi'
      th
    end

    # bề dày: số lớp, bề sâu, vị trí từng lớp tính từ mặt trong (offs) và khe dọc theo tường (gap)
    def self.types_for(th, joint, l, w, bond, gap, wythes = 2)
      if open?(bond)
        raise 'Kiểu hở: khe hở phải lớn hơn 0.' unless gap > 0
        limit = { 'dan' => w, 'luoi' => l * 0.5, 'xoi' => w * 0.8 }[bond]
        raise "#{BONDS[bond].capitalize}: khe hở quá lớn, viên không đủ chỗ gối. Giảm khe hở." if gap >= limit
      end
      case bond
      when 'ro'
        raise 'Kiểu rỗng xen hàng cần viên dài ít nhất gấp đôi viên rộng.' if l < 2 * w
        offs = wythes == 1 ? [l - w] : [0.0, l - w]
        { dai: { rings: offs.size, depth: w, tl: l, name: 'dọc', offs: offs, gap: joint },
          ngang: { rings: 1, depth: l, tl: w, name: 'ngang', offs: [0.0], gap: joint } }
      when 'dan'
        raise 'Đan hở cần viên dài ít nhất gấp đôi viên rộng.' if l < 2 * w
        { dai: { rings: 2, depth: w, tl: l, name: 'dọc', offs: [0.0, l - w], gap: gap },
          ngang: { rings: 1, depth: l, tl: w, name: 'ngang', offs: [0.0], gap: gap } }
      when 'luoi'
        { dai: { rings: 1, depth: w, tl: l, name: 'dọc', offs: [0.0], gap: gap } }
      else
        out = {}
        { dai: [w, l, 'dọc'], ngang: [l, w, 'ngang'] }.each do |k, (dep, tl, name)|
          n = [((th + joint) / (dep + joint) - 1e-6).ceil, 1].max
          depth = (th - (n - 1) * joint) / n
          raise 'Tường mỏng hơn mạch vữa, kiểm tra lại số liệu.' if depth <= 0.5
          out[k] = { rings: n, depth: depth, tl: tl, name: name, offs: (0...n).map { |r| r * (depth + joint) },
                     gap: bond == 'xoi' ? gap : joint }
        end
        out
      end
    end

    # hàng thứ cl của một tầng gồm những loại viên nào
    def self.row_types(bond, cl)
      return %i[dai ngang] if mixed?(bond)
      return cl.even? ? [:dai] : [:ngang] if bond == 'ro'
      return [:dai] if %w[doc luoi].include?(bond)
      return [:ngang] if bond == 'xoi'
      cl % (bond.to_i + 1) == bond.to_i ? [:ngang] : [:dai]
    end

    def self.wythes_of(p)
      p['wythes'].to_s == '1' ? 1 : 2
    end

    # hàng ngang thưa: tim viên đặt đúng mạch hàng dọc; đầu tường hở thì đẩy viên vào cho nguyên
    def self.headers(total, closed, start, period, body, count, holes)
      return slots(total, closed, start, period, body, count, holes) if closed
      list = []
      c = start + body / 2
      c -= period while c > 0
      while c < total + body
        if c > -body
          s0 = [[c - body / 2, 0.0].max, total - body].min
          list << [s0, s0 + body] if list.empty? || s0 >= list.last[1] - 1e-9
        end
        c += period
      end
      cut_holes(list, holes)
    end

    def self.gap_of(p)
      v = p['gap'].to_s.tr(',', '.')
      v.empty? ? 40.0 : v.to_f
    end

    def self.arch_warning(arch, pitch_real, brick_len)
      return nil unless arch
      rows = [(arch[:h] * 0.5 / pitch_real).floor, 1].max
      arch[:w] / 2 / rows > brick_len / 3.0 ? 'LƯU Ý: vòm giật mỗi hàng quá xa, xây thật dễ đổ; hãy tăng chiều cao vòm hoặc giảm bề rộng.' : nil
    end

    def self.plan(p)
      s = p['scale'].to_f
      brick = [p['bl'].to_f, p['bw'].to_f, p['bh'].to_f]
      kerf = p['kerf'].to_f
      ri = p['radius'].to_f / s
      thick = p['thick'].to_f / s
      arc = p['angle'].to_f
      joint = p['joint'].to_f / s
      raise 'Mọi kích thước và tỷ lệ phải lớn hơn 0.' unless [s, ri, thick, arc, *brick].all? { |v| v > 0 }
      raise 'Mạch vữa và mạch cắt không được âm.' if joint < 0 || kerf < 0
      raise 'Góc cung tối đa 360 độ.' if arc > 360
      tiers = tiers_of(p)
      arch = arch_of(p)

      # cỡ viên mini: tỷ lệ nguyên thì chia đều viên thật (trừ mạch cắt), còn lại thu đúng tỷ lệ
      whole = (s - s.round).abs < 1e-6 && s >= 2
      n = s.round
      l, w, h = brick.map { |v| whole ? (v - (n - 1) * kerf) / n : v / s }
      pitch_h = h + joint # mạch ngang đúng bằng số nhập
      raise 'Mạch cắt quá dày so với viên gạch.' unless [l, w, h].all? { |v| v > 0.5 }
      total_a = arc * Math::PI / 180
      closed = arc >= 359.999
      gap = gap_of(p) / s
      rmid = ri + thick / 2
      marc = arch && { w: arch[:w] / s, h: arch[:h] / s, sp: arch[:sp] / s }

      list = []
      info = []
      course = 0
      tiers.each_with_index do |tier, ti|
        th = tier_depth(tier[:bond], thick - tier[:cum] / s, l, w)
        courses = ((tier[:h] / s + joint) / pitch_h + 1e-6).floor
        raise "Tầng #{ti + 1}: thấp hơn một hàng gạch." if courses < 1
        types = types_for(th, joint, l, w, tier[:bond], gap, wythes_of(p))
        used = (0...courses).flat_map { |c| row_types(tier[:bond], c) }.uniq
        est = courses * types.values_at(*used).map { |t| t[:rings] }.max * (total_a * (ri + th) / (w + joint) + 2)
        raise "Khoảng #{est.round} viên, quá nặng. Giảm chiều cao, góc hoặc bán kính." if est > 40_000
        # so le trước–sau: các lớp trong một hàng dùng chung góc chia (theo lớp ngoài cùng), viên lớp trong gọt ngắn
        used.each do |key|
          ty = types[key]
          ref = ri + ty[:offs].last
          ty[:step] = 2 * Math.atan(ty[:tl] / 2 / ref) + ty[:gap] / ref
        end
        period = used.map { |k| types[k][:step] }
        period = mixed?(tier[:bond]) ? period.sum : nil
        count = nil
        if closed
          if period
            count = (2 * Math::PI / period).floor
            raise 'Bán kính quá nhỏ để xếp vòng tròn.' if count < 3
            f = 2 * Math::PI / count / period
            used.each { |k| types[k][:step] *= f }
            period = 2 * Math::PI / count
          else
            used.each do |k|
              ty = types[k]
              ty[:n] = (2 * Math::PI / ty[:step]).floor
              raise 'Bán kính quá nhỏ để xếp vòng tròn.' if ty[:n] < 3
              ty[:step] = 2 * Math::PI / ty[:n]
            end
          end
        end
        if tier[:bond] == 'ro' && used.include?(:ngang)
          types[:ngang][:step] = types[:dai][:step]
          types[:ngang][:n] = types[:dai][:n]
        end
        used.each do |key|
          ty = types[key]
          ty[:body] = (0...ty[:rings]).map do |r|
            inner = ri + ty[:offs][r]
            [ty[:step] - ty[:gap] / inner, 2 * Math.atan(ty[:tl] / 2 / inner)].min
          end
          ty[:lens] = ty[:body].each_with_index.map { |b, r| 2 * (ri + ty[:offs][r]) * Math.tan(b / 2) }
          raise 'Bán kính quá nhỏ so với bề dày: viên lớp trong phải gọt quá nửa. Tăng bán kính.' if ty[:lens].min < ty[:tl] * 0.5
        end

        courses.times do |cl|
          z = course * pitch_h + h / 2
          holes = openings(marc, z, total_a * rmid, closed).map { |c, hw| [c / rmid, hw / rmid] }
          keys = row_types(tier[:bond], cl)
          keys.each do |key|
            ty = types[key]
            ty[:rings].times do |r|
              inner = ri + ty[:offs][r]
              if mixed?(tier[:bond])
                per = period
                start = (course.odd? ? per / 2 : 0.0) + (key == :ngang ? types[:dai][:step] : 0.0)
                cnt = count
              else
                per = ty[:step]
                start = (course + (open?(tier[:bond]) ? 0 : r)).odd? ? per / 2 : 0.0 # lệch nửa viên giữa lớp trước và lớp sau
                cnt = ty[:n]
              end
              spans = if tier[:bond] != 'ro'
                        slots(total_a, closed, start, per, ty[:body][r], cnt, holes)
                      elsif key == :dai
                        slots(total_a, closed, 0.0, per, ty[:body][r], cnt, holes) # mạch các hàng thẳng cột
                      else
                        ref = ri + types[:dai][:offs].last
                        headers(total_a, closed, -joint / ref / 2 - ty[:body][r] / 2, per, ty[:body][r], cnt, holes)
                      end
              spans.each do |s0, e0|
                len = [2 * inner * Math.tan((e0 - s0) / 2), ty[:lens][r]].min
                next if len < ty[:tl] * (mixed?(tier[:bond]) ? 0.15 : 0.25) # xen dài ngắn cần viên chêm ở đầu tường
                list << { c: course, r: r, t: key, tier: ti, a: (s0 + e0) / 2, s0: s0, s1: e0, face: r == ty[:rings] - 1,
                          rm: inner + ty[:depth] / 2, len: len, w: ty[:depth], cut: len < ty[:lens][r] - 0.05 }
              end
            end
          end
          course += 1
          raise 'Quá 20.000 viên. Giảm chiều cao, góc hoặc bán kính.' if list.size > 20_000
        end
        info << { bond: tier[:bond], courses: courses, thick: th, set: tier[:set] / s, types: types.select { |k, _| used.include?(k) } }
      end
      raise 'Không xếp được viên nào: bán kính hoặc góc quá nhỏ.' if list.empty?
      per = yield_per_brick(brick, [l, w, h], kerf)
      raise 'Viên mini lớn hơn viên gạch thật.' if per < 1
      cuts = list.count { |x| x[:cut] }
      { bricks: list, s: s, stock: brick, tiers: info, l: l, w: w, h: h, courses: course, pitch_h: pitch_h,
        joint: joint, ri: ri, thick: thick, height: course * pitch_h - joint, per: per,
        full: list.size - cuts, cuts: cuts, buy: (list.size * 1.2 / per).ceil,
        sag: l * l / (8 * ri), warn: arch_warning(arch, pitch_h * s, brick[0]),
        face_len: total_a * (ri + thick), total_a: total_a }
    end

    # dữ liệu vẽ mặt đứng khai triển (mặt ngoài) cho khung xem trước
    def self.preview(r)
      ro = r[:ri] + r[:thick]
      rows = r[:bricks].select { |b| b[:face] }.map do |b|
        [(b[:s0] * ro).round(1), (b[:c] * r[:pitch_h]).round(1), ((b[:s1] - b[:s0]) * ro).round(1), r[:h].round(1),
         b[:t] == :ngang ? 1 : 0, b[:tier]]
      end
      { len: r[:face_len].round(1), h: r[:height].round(1), rows: rows.first(6000),
        tiers: r[:tiers].map { |t| [t[:courses] * r[:pitch_h], t[:thick].round(1)] },
        dims: dims(r, [r[:l], r[:w], r[:h]], r[:joint], r[:s], 1.0) }
    end

    # kích thước gạch + vữa; k = 1 nếu r tính bằng mm mô hình, k = tỷ lệ nếu r tính bằng mm thật
    def self.dims(r, mini, joint, s, k)
      l, w, h = mini
      j = joint / k
      ro = r[:tiers].any? { |t| t[:bond] == 'ro' }
      rows = [['Viên gạch: dài', l], ['Viên gạch: rộng', w], ['Viên gạch: cao', h], ['Mạch vữa (ngang và đứng)', j],
              ['Một hàng = cao + mạch', h + j]]
      rows += [['Nhịp một viên dọc = dài + mạch', l + j], ['Lỗ giữa hai viên ngang', l + j - w]] if ro
      long = lambda { |b| b[:t] == :ngang ? b[:w] : b[:len] } # viên ngang: chiều dài đâm vào tường
      groups = r[:bricks].group_by { |b| [b[:t] == :ngang ? 'ngang' : 'dọc', (long.call(b) / k).round(1)] }
      cut = groups.map { |(name, _), a| [name, long.call(a[0]) / k, a.size] }.sort_by { |x| -x[2] }
      { s: s, l: l, w: w, h: h, j: j, ro: ro, rows: rows.map { |n, v| [n, fmt(v), fmt(v * s)] },
        cut: cut.first(8).map { |n, len, c| [n, fmt(len), fmt(len * s), c] }, more: cut.drop(8).inject(0) { |a, x| a + x[2] } }
    end

    def self.dim_text(d)
      'Gạch mini ' + [d[:l], d[:w], d[:h]].map { |v| fmt(v) }.join(' × ') + " mm, mạch vữa #{fmt(d[:j])} mm (thật #{fmt(d[:j] * d[:s])} mm). "
    end

    # ---------- xếp theo đường đã chọn (kích thước thật, mm) ----------
    # segs: [[[x,y,z],[x,y,z]], ...] -> các đường liền, ngắt ở ngã ba và góc gãy > 35 độ
    def self.chains(segs)
      key = lambda { |q| q.map { |v| v.round(1) } }
      adj = Hash.new { |h, k| h[k] = [] }
      pos = {}
      segs.each_with_index do |(a, b), i|
        ka = key.call(a)
        kb = key.call(b)
        next if ka[0, 2] == kb[0, 2] # bỏ cạnh đứng
        pos[ka] = a
        pos[kb] = b
        adj[ka] << [i, kb]
        adj[kb] << [i, ka]
      end
      through = lambda do |k|
        next false unless adj[k].size == 2
        u, v = adj[k].map { |_, o| [pos[o][0] - pos[k][0], pos[o][1] - pos[k][1]] }
        cos = -(u[0] * v[0] + u[1] * v[1]) / (Math.hypot(*u) * Math.hypot(*v))
        cos > Math.cos(35 * Math::PI / 180)
      end
      used = {}
      out = []
      walk = lambda do |start, first|
        pts = [pos[start]]
        e = first
        while e && !used[e[0]]
          used[e[0]] = true
          k = e[1]
          pts << pos[k]
          e = through.call(k) ? adj[k].find { |i, _| !used[i] } : nil
        end
        closed = pts.size > 3 && key.call(pts.first) == key.call(pts.last)
        out << { pts: pts, closed: closed }
      end
      adj.keys.reject { |k| through.call(k) }.each { |k| adj[k].each { |e| walk.call(k, e) unless used[e[0]] } }
      adj.keys.each { |k| adj[k].each { |e| walk.call(k, e) unless used[e[0]] } } # vòng kín
      out
    end

    # dời đường sang trái một đoạn d (nối góc kiểu miter)
    def self.offset(pts, d, closed)
      nrm = pts.each_cons(2).map do |a, b|
        len = Math.hypot(b[0] - a[0], b[1] - a[1])
        [-(b[1] - a[1]) / len, (b[0] - a[0]) / len]
      end
      pts.each_with_index.map do |q, i|
        n1 = i > 0 ? nrm[i - 1] : (closed ? nrm.last : nrm.first)
        n2 = i < nrm.size ? nrm[i] : (closed ? nrm.first : nrm.last)
        k = d / (1 + n1[0] * n2[0] + n1[1] * n2[1])
        [q[0] + (n1[0] + n2[0]) * k, q[1] + (n1[1] + n2[1]) * k]
      end
    end

    # điểm trên đường dời, ứng với vị trí s đo trên tim tường (st: vị trí các đỉnh tim)
    def self.at(line, st, s)
      i = (st.bsearch_index { |v| v > s } || st.size) - 1
      i = [[i, 0].max, st.size - 2].min
      f = (s - st[i]) / (st[i + 1] - st[i])
      [0, 1].map { |k| line[i][k] + (line[i + 1][k] - line[i][k]) * f }
    end

    def self.path_plan(segs, p)
      s = p['scale'].to_f
      brick = [p['bl'].to_f, p['bw'].to_f, p['bh'].to_f]
      kerf = p['kerf'].to_f
      thick = p['thick'].to_f
      joint = p['joint'].to_f
      raise 'Mọi kích thước và tỷ lệ phải lớn hơn 0.' unless [s, thick, *brick].all? { |v| v > 0 }
      raise 'Mạch vữa và mạch cắt không được âm.' if joint < 0 || kerf < 0
      tiers = tiers_of(p)
      arch = arch_of(p)
      gap = gap_of(p)
      whole = (s - s.round).abs < 1e-6 && s >= 2
      mini = brick.map { |v| whole ? (v - (s.round - 1) * kerf) / s.round : v / s }
      raise 'Mạch cắt quá dày so với viên gạch.' unless mini.all? { |v| v > 0.5 }
      l, w, h = mini.map { |v| v * s }
      pitch_h = h + joint # mạch ngang đúng bằng số nhập
      tiers.each_with_index do |t, i|
        t[:courses] = ((t[:h] + joint) / pitch_h + 1e-6).floor
        raise "Tầng #{i + 1}: thấp hơn một hàng gạch." if t[:courses] < 1
      end
      courses = tiers.sum { |t| t[:courses] }
      paths = chains(segs)
      raise 'Chưa chọn được cạnh nằm ngang nào. Chọn các cạnh chân tường rồi bấm lại.' if paths.empty?
      all = paths.flat_map { |c| c[:pts] }
      mid = [0, 1].map { |k| all.map { |q| q[k] }.sum / all.size }
      list = []
      lengths = []
      paths.each_with_index do |c, pi|
        pts = c[:pts].map { |q| q[0, 2] }
        z0 = c[:pts].map { |q| q[2] }.min
        turn = pts.each_cons(3).sum do |a, b, e|
          Math.atan2((b[0] - a[0]) * (e[1] - b[1]) - (b[1] - a[1]) * (e[0] - b[0]),
                     (b[0] - a[0]) * (e[0] - b[0]) + (b[1] - a[1]) * (e[1] - b[1]))
        end
        if turn.abs < 0.02 # đường thẳng: "phía trong" là phía quay về tâm vùng chọn
          a, b = pts.first, pts.last
          turn = (b[0] - a[0]) * (mid[1] - a[1]) - (b[1] - a[1]) * (mid[0] - a[0])
        end
        inward = turn >= 0 ? 1 : -1
        course = 0
        tiers.each_with_index do |tier, ti|
          th = tier_depth(tier[:bond], thick - tier[:cum], l, w)
          # mặt trong cố định, tầng trên thụt mặt ngoài vào
          shift = case p['align']
                  when 'trong' then -th / 2
                  when 'tim' then (thick - th) / 2
                  else thick - th / 2
                  end
          center = offset(pts, inward * shift, c[:closed])
          st = [0.0]
          center.each_cons(2) { |a, b| st << st.last + Math.hypot(b[0] - a[0], b[1] - a[1]) }
          total = st.last
          lengths[pi] ||= total
          types = types_for(th, joint, l, w, tier[:bond], gap, wythes_of(p))
          used = (0...tier[:courses]).flat_map { |k| row_types(tier[:bond], k) }.uniq
          used.each do |key|
            ty = types[key]
            ty[:lines] = (0...ty[:rings]).map do |r|
              from_right = inward > 0 ? th - ty[:depth] - ty[:offs][r] : ty[:offs][r] # offs tính từ mặt trong
              offset(center, -th / 2 + ty[:depth] / 2 + from_right, c[:closed])
            end
            ratio = ty[:lines].map { |ln| ln.each_cons(2).sum { |a, b| Math.hypot(b[0] - a[0], b[1] - a[1]) } / total }.max
            ty[:step] = (ty[:tl] + ty[:gap]) / ratio
          end
          period = nil
          count = nil
          if mixed?(tier[:bond])
            period = types[:dai][:step] + types[:ngang][:step]
            if c[:closed]
              count = [(total / period).ceil, 1].max
              f = total / count / period
              used.each { |k| types[k][:step] *= f }
              period = total / count
            end
          elsif c[:closed]
            used.each do |k|
              ty = types[k]
              ty[:n] = [(total / ty[:step]).ceil, 1].max
              ty[:step] = total / ty[:n]
            end
          end
          if tier[:bond] == 'ro' && used.include?(:ngang)
            types[:ngang][:step] = types[:dai][:step]
            types[:ngang][:n] = types[:dai][:n]
          end
          tier[:courses].times do |cl|
            z = course * pitch_h
            holes = openings(arch, z + brick[2] / 2, total, c[:closed])
            row_types(tier[:bond], cl).each do |key|
              ty = types[key]
              ty[:lines].each_with_index do |ln, r|
                if mixed?(tier[:bond])
                  per = period
                  start = (course.odd? ? per / 2 : 0.0) + (key == :ngang ? types[:dai][:step] : 0.0)
                  cnt = count
                  body = ty[:step]
                else
                  per = body = ty[:step]
                  start = (course + (open?(tier[:bond]) ? 0 : r)).odd? ? per / 2 : 0.0
                  cnt = ty[:n]
                end
                face = r == ty[:rings] - 1
                piece_gap = ty[:gap]
                spans = if tier[:bond] != 'ro'
                          slots(total, c[:closed], start, per, body, cnt, holes)
                        elsif key == :dai
                          slots(total, c[:closed], 0.0, per, body, cnt, holes)
                        else
                          piece_gap = 0.0
                          headers(total, c[:closed], -joint / 2 - ty[:tl] / 2, per, ty[:tl], cnt, holes)
                        end
                spans.each do |s0, s1|
                  pt = lambda { |v| at(ln, st, c[:closed] ? v % total : v) }
                  q0 = pt.call(s0)
                  q1 = if !c[:closed] && s1 >= total then ln.last
                       else pt.call(s1)
                       end
                  dx = q1[0] - q0[0]
                  dy = q1[1] - q0[1]
                  len = [Math.hypot(dx, dy) - piece_gap, ty[:tl]].min
                  next if len < ty[:tl] * (mixed?(tier[:bond]) ? 0.15 : 0.25)
                  list << { c: course, t: key, tier: ti, path: pi, face: face, s0: s0, s1: s1, gap: piece_gap,
                            x: (q0[0] + q1[0]) / 2, y: (q0[1] + q1[1]) / 2, z: z0, a: Math.atan2(dy, dx),
                            len: len, w: ty[:depth], cut: len < ty[:tl] * 0.9 }
                end
              end
            end
            course += 1
            raise 'Quá 20.000 viên. Chọn ít đường hơn hoặc giảm chiều cao.' if list.size > 20_000
          end
          tier[:thick] = th
        end
      end
      raise 'Không xếp được viên nào: đường chọn quá ngắn.' if list.empty?
      per = yield_per_brick(brick, mini, kerf)
      cuts = list.count { |x| x[:cut] }
      { bricks: list, s: s, mini: mini, h: h, pitch_h: pitch_h, courses: courses, tiers: tiers, paths: paths.size, lengths: lengths,
        joint: joint, warn: arch_warning(arch, pitch_h, brick[0]),
        full: list.size - cuts, cuts: cuts, per: per, buy: (list.size * 1.2 / per).ceil }
    end

    # xem trước theo đường chọn: khai triển đường dài nhất
    def self.path_preview(r)
      pi = r[:lengths].each_with_index.max_by { |v, _| v }[1]
      rows = r[:bricks].select { |b| b[:path] == pi && b[:face] }.map do |b|
        [b[:s0].round(1), (b[:c] * r[:pitch_h]).round(1), [b[:s1] - b[:s0] - b[:gap], 1].max.round(1), r[:h].round(1),
         b[:t] == :ngang ? 1 : 0, b[:tier]]
      end
      { len: r[:lengths][pi].round(1), h: (r[:courses] * r[:pitch_h]).round(1), rows: rows.first(6000),
        tiers: r[:tiers].map { |t| [t[:courses] * r[:pitch_h], t[:thick].round(1)] },
        dims: dims(r, r[:mini], r[:joint], r[:s], r[:s]) }
    end

    def self.path_summary(r, s)
      t = dim_text(dims(r, r[:mini], r[:joint], s, s))
      t << "Đã xếp theo #{r[:paths]} đường, #{r[:tiers].size} tầng, #{r[:courses]} hàng, kích thước thật trong mô hình. " \
          "#{r[:full]} viên nguyên + #{r[:cuts]} viên cắt ngắn. Làm mô hình 1/#{fmt(s)}: mua khoảng #{r[:buy]} viên gạch thật " \
          '(đã cộng 20% hao vỡ). Tường cũ vẫn giữ nguyên, bạn ẩn đi để xem gạch. Chỗ hai tường giao nhau có thể chồng viên.'
      t << " #{r[:warn]}" if r[:warn]
      t
    end

    def self.selected_segments
      segs = Sketchup.active_model.selection.grep(Sketchup::Edge).map do |e|
        [e.start, e.end].map { |v| v.position.to_a.map { |n| n.to_f * 25.4 } }
      end
      raise 'Chưa chọn cạnh nào. Chọn các cạnh chân tường (giữ Ctrl để chọn thêm) rồi bấm lại.' if segs.empty?
      segs
    end

    def self.build_selected(p)
      return js("progFail('Đang chạy, đợi xong đã.')") if @busy
      model = Sketchup.active_model
      r = path_plan(selected_segments, p)
      Sketchup.write_default(PREF, 'params', p.to_json.tr('"', "'"))
      model.start_operation('Xếp gạch theo đường chọn', true)
      mat = model.materials['Gach nung'] || model.materials.add('Gach nung')
      mat.color = Sketchup::Color.new(178, 84, 52)
      group = model.active_entities.add_group
      group.name = 'Gach xep theo duong chon'
      rows = r[:bricks].group_by { |b| b[:c] }
      run_rows(model, group, r[:courses], path_summary(r, p['scale'].to_f)) do |course|
        (rows[course] || []).each do |b|
          pos = Geom::Point3d.new(b[:x].mm, b[:y].mm, (b[:z] + course * r[:pitch_h]).mm)
          tr = Geom::Transformation.translation(pos) * Geom::Transformation.rotation(ORIGIN, Z_AXIS, b[:a])
          group.entities.add_instance(brick_def(model, b[:len].round(1), b[:w].round(1), r[:h].round(1), mat), tr)
        end
      end
    rescue StandardError => e
      @busy = false
      js("progFail(#{e.message.to_json})")
    end

    def self.summary(r, s)
      t = "Tỷ lệ 1/#{fmt(s)}. Tường mô hình: bán kính trong #{fmt(r[:ri])} mm, dày chân #{fmt(r[:thick])} mm, cao #{fmt(r[:height])} mm. "
      t << "Viên cắt #{fmt(r[:l])} × #{fmt(r[:w])} × #{fmt(r[:h])} mm"
      t << ' (cạnh gốc → cạnh mini: ' + r[:stock].zip([r[:l], r[:w], r[:h]]).map { |a, b| "#{fmt(a)} → #{fmt(b)} = 1/#{format('%.2f', a / b).tr('.', ',')}" }.join('; ') + '). '
      r[:tiers].each_with_index do |tier, i|
        t << "Tầng #{i + 1}: #{BONDS[tier[:bond]]}, #{tier[:courses]} hàng, dày #{fmt(tier[:thick])} mm"
        t << ", thụt #{fmt(tier[:set])} mm" if tier[:set] > 0
        t << ' (' + tier[:types].values.map { |ty| "viên #{ty[:name]}: #{ty[:rings]} lớp, sâu #{fmt(ty[:depth])}, dài trong → ngoài #{ty[:lens].map { |x| fmt(x) }.join(' / ')}" }.join('; ') + '). '
      end
      t << "Mạch vữa #{fmt(r[:joint])} mm trên mô hình (thật #{fmt(r[:joint] * s)} mm). "
      t << "#{r[:full]} viên nguyên + #{r[:cuts]} viên cắt ngắn. "
      t << "1 viên thật cắt được #{r[:per]} viên, nên mua #{r[:buy]} viên (đã cộng 20% hao vỡ)."
      t << ' LƯU Ý: bán kính nhỏ, mạch ngoài hở lớn; nên tăng bán kính.' if r[:sag] > r[:joint]
      t << " #{r[:warn]}" if r[:warn]
      t
    end

    def self.fmt(v)
      ((v * 10).round / 10.0).to_s.sub(/\.0$/, '').tr('.', ',')
    end

    # ---------- dựng trong SketchUp ----------
    def self.brick_def(model, len, w, h, mat)
      name = format('Gach %.1f x %.1f x %.1f', len, w, h)
      d = model.definitions[name]
      return d if d && d.entities.length > 0
      d = model.definitions.add(name)
      x = len.mm / 2
      y = w.mm / 2
      f = d.entities.add_face([-x, -y, 0], [x, -y, 0], [x, y, 0], [-x, y, 0])
      f.reverse! if f.normal.z < 0
      f.pushpull(h.mm)
      d.entities.grep(Sketchup::Face).each { |fc| fc.material = mat }
      d
    end

    def self.place(model, ents, r, course, mat)
      r[:bricks].each do |b|
        next unless b[:c] == course
        pos = Geom::Point3d.new((b[:rm] * Math.cos(b[:a])).mm, (b[:rm] * Math.sin(b[:a])).mm, (course * r[:pitch_h]).mm)
        tr = Geom::Transformation.translation(pos) *
             Geom::Transformation.rotation(ORIGIN, Z_AXIS, b[:a] - Math::PI / 2)
        ents.add_instance(brick_def(model, b[:len].round(1), b[:w], r[:h], mat), tr)
      end
    end

    def self.run_rows(model, group, n, done_text, &row)
      @busy = true
      js("progStart(#{n})")
      course = 0
      step = lambda do
        begin
          row.call(course)
          course += 1
          js("progStep(#{course}, #{n})")
          Sketchup.status_text = "Tường gạch: hàng #{course}/#{n}"
          if course < n
            PhucBoTool.once(0.01) { step.call }
          else
            model.commit_operation
            @busy = false
            Sketchup.status_text = ''
            model.active_view.zoom(group)
            js("progDone(#{done_text.to_json})")
          end
        rescue StandardError => e
          model.abort_operation
          @busy = false
          js("progFail(#{"Lỗi khi dựng: #{e.message}".to_json})")
        end
      end
      PhucBoTool.once(0.05) { step.call }
    end

    def self.build(p)
      return js("progFail('Đang chạy, đợi xong đã.')") if @busy
      r = plan(p)
      Sketchup.write_default(PREF, 'params', p.to_json.tr('"', "'"))
      model = Sketchup.active_model
      model.start_operation('Tường gạch cong', true)
      mat = model.materials['Gach nung'] || model.materials.add('Gach nung')
      mat.color = Sketchup::Color.new(178, 84, 52)
      group = model.active_entities.add_group
      group.name = "Tuong gach cong 1-#{p['scale']}"
      run_rows(model, group, r[:courses], summary(r, p['scale'].to_f)) do |course|
        place(model, group.entities, r, course, mat)
      end
    rescue StandardError => e
      @busy = false
      js("progFail(#{e.message.to_json})")
    end

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Tường gạch cong', preferences_key: PREF,
                                resizable: true, width: 460, height: 760)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') do |_c, _a|
        saved = Sketchup.read_default(PREF, 'params', '').to_s
        js("setParams(#{saved.tr("'", '"')})") unless saved.empty?
      end
      @dlg.add_action_callback('calc') do |_c, json|
        begin
          p = JSON.parse(json)
          r = plan(p)
          js("showText(#{summary(r, p['scale'].to_f).to_json}); draw(#{preview(r).to_json})")
        rescue StandardError => e
          js("showText(#{e.message.to_json}); draw(null)")
        end
      end
      @dlg.add_action_callback('pvsel') do |_c, json|
        begin
          r = path_plan(selected_segments, JSON.parse(json))
          note = "Xem trước theo đường chọn (chưa dựng): #{r[:full] + r[:cuts]} viên, hình là đường dài nhất khai triển. #{r[:warn]}"
          js("showText(#{note.to_json}); draw(#{path_preview(r).to_json})")
        rescue StandardError => e
          js("showText(#{e.message.to_json}); draw(null)")
        end
      end
      @dlg.add_action_callback('build') { |_c, json| build(JSON.parse(json)) }
      @dlg.add_action_callback('selected') { |_c, json| build_selected(JSON.parse(json)) }
      @dlg.show
    end
  end
end
