# encoding: UTF-8
# @name: Tường gạch cong (mô hình)
# @group: Mô hình
# @desc: Thu nhỏ tường theo tỷ lệ, xếp gạch cong hoặc tròn theo kiểu xây thật (3 dọc 1 ngang...), đếm viên cần mua.
# @version: 1.4.0
# @date: 2026-12-05
# @icon: grid-3x3
# @module: PhucBoTool::TuongGachCong
require 'json'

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

    def self.plan(p)
      s = p['scale'].to_f
      brick = [p['bl'].to_f, p['bw'].to_f, p['bh'].to_f]
      kerf = p['kerf'].to_f
      ri = p['radius'].to_f / s
      thick = p['thick'].to_f / s
      height = p['height'].to_f / s
      arc = p['angle'].to_f
      joint = p['joint'].to_f / s
      raise 'Mọi kích thước và tỷ lệ phải lớn hơn 0.' unless [s, ri, thick, height, arc, *brick].all? { |v| v > 0 }
      raise 'Mạch vữa và mạch cắt không được âm.' if joint < 0 || kerf < 0
      raise 'Góc cung tối đa 360 độ.' if arc > 360

      # cỡ viên mini: tỷ lệ nguyên thì chia đều viên thật (trừ mạch cắt), còn lại thu đúng tỷ lệ
      whole = (s - s.round).abs < 1e-6 && s >= 2
      n = s.round
      l, w, h = brick.map { |v| whole ? (v - (n - 1) * kerf) / n : v / s }
      pitch_h = brick[2] / s + joint
      raise 'Mạch cắt quá dày so với viên gạch.' unless [l, w, h].all? { |v| v > 0.5 }

      # bề dày: số lớp gạch theo chiều dày, gọt bề rộng viên cho khít
      rings = [((thick + joint) / (w + joint) - 1e-6).ceil, 1].max
      rw = (thick - (rings - 1) * joint) / rings
      raise 'Tường mỏng hơn mạch vữa, kiểm tra lại số liệu.' if rw <= 0.5
      courses = ((height + joint) / pitch_h + 1e-6).floor
      raise 'Chiều cao nhỏ hơn một hàng gạch.' if courses < 1
      total_a = arc * Math::PI / 180
      full_circle = arc >= 359.999
      min_len = l * 0.25
      est = courses * rings * (total_a * (ri + thick) / (l + joint) + 2)
      raise "Khoảng #{est.round} viên, quá nặng. Giảm chiều cao, góc hoặc bán kính." if est > 20_000

      # kiểu xây: số hàng dọc giữa hai hàng ngang (0 = toàn ngang, 'doc' = toàn dọc)
      bond = (p['bond'] || '3').to_s
      raise 'Kiểu xây không hợp lệ.' unless %w[doc 0 1 3 5].include?(bond)
      # hàng ngang: viên quay đầu ra mặt tường, chiều dài nằm theo bề dày (gọt cho khít)
      hn = [((thick + joint) / (l + joint) - 1e-6).ceil, 1].max
      hd = (thick - (hn - 1) * joint) / hn
      types = { dai: { rings: rings, depth: rw, tl: l, name: 'dọc' }, ngang: { rings: hn, depth: hd, tl: w, name: 'ngang' } }
      is_header = lambda { |c| bond != 'doc' && c % (bond.to_i + 1) == bond.to_i }
      used = (0...courses).map { |c| is_header.call(c) ? :ngang : :dai }.uniq
      # so le trước–sau: các lớp trong một hàng dùng chung góc chia (theo lớp ngoài cùng), viên lớp trong gọt ngắn
      used.each do |key|
        ty = types[key]
        ref = ri + (ty[:rings] - 1) * (ty[:depth] + joint)
        step = 2 * Math.atan(ty[:tl] / 2 / ref) + joint / ref
        if full_circle
          cnt = (2 * Math::PI / step).floor
          raise 'Bán kính quá nhỏ để xếp vòng tròn.' if cnt < 3
          ty[:n] = cnt
          step = 2 * Math::PI / cnt
        end
        ty[:step] = step
        ty[:lens] = (0...ty[:rings]).map do |r|
          inner = ri + r * (ty[:depth] + joint)
          [2 * inner * Math.tan((step - joint / inner) / 2), ty[:tl]].min
        end
        raise 'Bán kính quá nhỏ so với bề dày: viên lớp trong phải gọt quá nửa. Tăng bán kính.' if ty[:lens].min < ty[:tl] * 0.5
      end

      list = []
      courses.times do |c|
        key = is_header.call(c) ? :ngang : :dai
        ty = types[key]
        step = ty[:step]
        ty[:rings].times do |r|
          inner = ri + r * (ty[:depth] + joint)
          rm = inner + ty[:depth] / 2
          full = ty[:lens][r]
          b = 2 * Math.atan(full / 2 / inner) # góc viên gạch chiếm, tính ở mặt trong
          shift = (c + r).odd? ? step / 2 : 0.0 # lệch nửa viên giữa lớp trước và lớp sau
          if full_circle
            ty[:n].times do |i|
              list << { c: c, r: r, t: key, a: i * step + shift, rm: rm, len: full, w: ty[:depth], cut: false }
            end
          else
            k = shift > 0 ? -1 : 0
            loop do
              a = k * step + shift
              k += 1
              break if a >= total_a - 1e-9
              s0 = [a, 0.0].max
              e0 = [a + b, total_a].min
              next if e0 <= s0
              len = [2 * inner * Math.tan((e0 - s0) / 2), full].min
              next if len < ty[:tl] * 0.25
              list << { c: c, r: r, t: key, a: (s0 + e0) / 2, rm: rm, len: len, w: ty[:depth], cut: len < full - 0.05 }
            end
          end
        end
      end
      raise 'Không xếp được viên nào: bán kính hoặc góc quá nhỏ.' if list.empty?
      per = yield_per_brick(brick, [l, w, h], kerf)
      raise 'Viên mini lớn hơn viên gạch thật.' if per < 1
      cuts = list.count { |x| x[:cut] }
      { bricks: list, stock: brick, bond: bond, types: types.select { |k, _| used.include?(k) }, l: l, w: w, h: h, rw: rw, rings: rings, courses: courses, pitch_h: pitch_h,
        joint: joint, ri: ri, thick: thick, height: courses * pitch_h - joint, per: per,
        full: list.size - cuts, cuts: cuts, buy: (list.size * 1.2 / per).ceil,
        sag: l * l / (8 * ri) }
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
      height = p['height'].to_f
      joint = p['joint'].to_f
      raise 'Mọi kích thước và tỷ lệ phải lớn hơn 0.' unless [s, thick, height, *brick].all? { |v| v > 0 }
      raise 'Mạch vữa và mạch cắt không được âm.' if joint < 0 || kerf < 0
      whole = (s - s.round).abs < 1e-6 && s >= 2
      mini = brick.map { |v| whole ? (v - (s.round - 1) * kerf) / s.round : v / s }
      raise 'Mạch cắt quá dày so với viên gạch.' unless mini.all? { |v| v > 0.5 }
      l, w, h = mini.map { |v| v * s }
      pitch_h = brick[2] + joint
      courses = ((height + joint) / pitch_h + 1e-6).floor
      raise 'Chiều cao nhỏ hơn một hàng gạch.' if courses < 1
      bond = (p['bond'] || '3').to_s
      raise 'Kiểu xây không hợp lệ.' unless %w[doc 0 1 3 5].include?(bond)
      types = {}
      { dai: [w, l], ngang: [l, w] }.each do |k, (dep, tl)|
        n = [((thick + joint) / (dep + joint) - 1e-6).ceil, 1].max
        depth = (thick - (n - 1) * joint) / n
        raise 'Tường mỏng hơn mạch vữa.' if depth <= 1
        types[k] = { rings: n, depth: depth, tl: tl }
      end
      paths = chains(segs)
      raise 'Chưa chọn được cạnh nằm ngang nào. Chọn các cạnh chân tường rồi bấm lại.' if paths.empty?
      all = paths.flat_map { |c| c[:pts] }
      mid = [0, 1].map { |k| all.map { |q| q[k] }.sum / all.size }
      list = []
      paths.each do |c|
        pts = c[:pts].map { |q| q[0, 2] }
        z0 = c[:pts].map { |q| q[2] }.min
        side = 0
        if p['align'] != 'tim'
          turn = pts.each_cons(3).sum do |a, b, e|
            Math.atan2((b[0] - a[0]) * (e[1] - b[1]) - (b[1] - a[1]) * (e[0] - b[0]),
                       (b[0] - a[0]) * (e[0] - b[0]) + (b[1] - a[1]) * (e[1] - b[1]))
          end
          if turn.abs < 0.02 # đường thẳng: "phía trong" là phía quay về tâm vùng chọn
            a, b = pts.first, pts.last
            turn = (b[0] - a[0]) * (mid[1] - a[1]) - (b[1] - a[1]) * (mid[0] - a[0])
          end
          inward = turn >= 0 ? 1 : -1
          side = p['align'] == 'trong' ? -inward : inward # 'trong': đường chọn là mặt trong
        end
        center = offset(pts, side * thick / 2, c[:closed])
        st = [0.0]
        center.each_cons(2) { |a, b| st << st.last + Math.hypot(b[0] - a[0], b[1] - a[1]) }
        total = st.last
        types.each do |key, ty|
          lines = (0...ty[:rings]).map do |r|
            offset(center, -thick / 2 + ty[:depth] / 2 + r * (ty[:depth] + joint), c[:closed])
          end
          ratio = lines.map { |ln| ln.each_cons(2).sum { |a, b| Math.hypot(b[0] - a[0], b[1] - a[1]) } / total }.max
          step = (ty[:tl] + joint) / ratio
          step = total / [(total / step).ceil, 1].max if c[:closed]
          ty[:lines] = lines
          ty[:step] = step
        end
        courses.times do |cr|
          key = bond != 'doc' && cr % (bond.to_i + 1) == bond.to_i ? :ngang : :dai
          ty = types[key]
          step = ty[:step]
          ty[:lines].each_with_index do |ln, r|
            k = (cr + r).odd? ? -1 : 0
            shift = (cr + r).odd? ? step / 2 : 0.0
            loop do
              a = k * step + shift
              k += 1
              break if a >= total - 1e-6
              pieces = [[[a, 0.0].max, [a + step, total].min]]
              # vòng kín: viên vắt qua điểm đầu thì đặt nguyên viên
              if c[:closed]
                next if a < -1e-6
                pieces = [[a, a + step]]
              end
              pieces.each do |s0, s1|
                next if s1 <= s0
                pt = lambda { |v| at(ln, st, c[:closed] ? v % total : v) }
                q0 = pt.call(s0)
                q1 = s1 >= total && !c[:closed] ? ln.last : pt.call(s1 > total ? s1 - total : s1)
                dx = q1[0] - q0[0]
                dy = q1[1] - q0[1]
                len = [Math.hypot(dx, dy) - joint, ty[:tl]].min
                next if len < ty[:tl] * 0.25
                list << { c: cr, x: (q0[0] + q1[0]) / 2, y: (q0[1] + q1[1]) / 2, z: z0, a: Math.atan2(dy, dx),
                          len: len, w: ty[:depth], cut: len < ty[:tl] * 0.9 }
              end
              raise 'Quá 20.000 viên. Chọn ít đường hơn hoặc giảm chiều cao.' if list.size > 20_000
            end
          end
        end
      end
      raise 'Không xếp được viên nào: đường chọn quá ngắn.' if list.empty?
      per = yield_per_brick(brick, mini, kerf)
      cuts = list.count { |x| x[:cut] }
      { bricks: list, h: h, pitch_h: pitch_h, courses: courses, paths: paths.size,
        full: list.size - cuts, cuts: cuts, per: per, buy: (list.size * 1.2 / per).ceil }
    end

    def self.path_summary(r, s)
      "Đã xếp theo #{r[:paths]} đường, #{r[:courses]} hàng, kích thước thật trong mô hình. " \
      "#{r[:full]} viên nguyên + #{r[:cuts]} viên cắt ngắn. Làm mô hình 1/#{fmt(s)}: mua khoảng #{r[:buy]} viên gạch thật " \
      '(đã cộng 20% hao vỡ). Tường cũ vẫn giữ nguyên, bạn ẩn đi để xem gạch. Chỗ hai tường giao nhau có thể chồng viên.'
    end

    def self.build_selected(p)
      return js("progFail('Đang chạy, đợi xong đã.')") if @busy
      model = Sketchup.active_model
      segs = model.selection.grep(Sketchup::Edge).map do |e|
        [e.start, e.end].map { |v| v.position.to_a.map { |n| n.to_f * 25.4 } }
      end
      raise 'Chưa chọn cạnh nào. Chọn các cạnh chân tường (giữ Ctrl để chọn thêm) rồi bấm lại.' if segs.empty?
      r = path_plan(segs, p)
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
      t = "Tỷ lệ 1/#{fmt(s)}. Tường mô hình: bán kính trong #{fmt(r[:ri])} mm, dày #{fmt(r[:thick])} mm, cao #{fmt(r[:height])} mm. "
      t << "Viên cắt #{fmt(r[:l])} × #{fmt(r[:w])} × #{fmt(r[:h])} mm"
      kieu = { 'doc' => 'toàn dọc', '0' => 'toàn ngang', '1' => '1 dọc 1 ngang (kiểu Anh)',
               '3' => '3 dọc 1 ngang', '5' => '5 dọc 1 ngang' }[r[:bond]]
      t << ' (cạnh gốc → cạnh mini: ' + r[:stock].zip([r[:l], r[:w], r[:h]]).map { |a, b| "#{fmt(a)} → #{fmt(b)} = 1/#{format('%.2f', a / b).tr('.', ',')}" }.join('; ') + ')'
      t << ". Kiểu xây: #{kieu}, #{r[:courses]} hàng. "
      r[:types].each_value do |ty|
        t << "Hàng #{ty[:name]}: #{ty[:rings]} lớp theo bề dày, mỗi viên sâu #{fmt(ty[:depth])} mm, " \
             "dài theo cung (trong → ngoài) #{ty[:lens].map { |x| fmt(x) }.join(' / ')} mm. "
      end
      t << "#{r[:full]} viên nguyên + #{r[:cuts]} viên cắt ngắn. "
      t << "1 viên thật cắt được #{r[:per]} viên, nên mua #{r[:buy]} viên (đã cộng 20% hao vỡ)."
      t << ' LƯU Ý: bán kính nhỏ, mạch ngoài hở lớn; nên tăng bán kính.' if r[:sag] > r[:joint]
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
            UI.start_timer(0.01, false) { step.call }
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
      UI.start_timer(0.05, false) { step.call }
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
                                resizable: true, width: 360, height: 640)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('ready') do |_c, _a|
        saved = Sketchup.read_default(PREF, 'params', '').to_s
        js("setParams(#{saved.tr("'", '"')})") unless saved.empty?
      end
      @dlg.add_action_callback('calc') do |_c, json|
        begin
          p = JSON.parse(json)
          js("showText(#{summary(plan(p), p['scale'].to_f).to_json})")
        rescue StandardError => e
          js("showText(#{e.message.to_json})")
        end
      end
      @dlg.add_action_callback('build') { |_c, json| build(JSON.parse(json)) }
      @dlg.add_action_callback('selected') { |_c, json| build_selected(JSON.parse(json)) }
      @dlg.show
    end
  end
end
