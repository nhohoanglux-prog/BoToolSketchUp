# encoding: UTF-8
# @name: Tường gạch cong (mô hình)
# @group: Mô hình
# @desc: Thu nhỏ tường theo tỷ lệ, xếp gạch cong hoặc tròn theo kiểu xây thật (3 dọc 1 ngang...), đếm viên cần mua.
# @version: 1.2.0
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
      { bricks: list, bond: bond, types: types.select { |k, _| used.include?(k) }, l: l, w: w, h: h, rw: rw, rings: rings, courses: courses, pitch_h: pitch_h,
        joint: joint, ri: ri, thick: thick, height: courses * pitch_h - joint, per: per,
        full: list.size - cuts, cuts: cuts, buy: (list.size * 1.2 / per).ceil,
        sag: l * l / (8 * ri) }
    end

    def self.summary(r, s)
      t = "Tỷ lệ 1/#{fmt(s)}. Tường mô hình: bán kính trong #{fmt(r[:ri])} mm, dày #{fmt(r[:thick])} mm, cao #{fmt(r[:height])} mm. "
      t << "Viên cắt #{fmt(r[:l])} × #{fmt(r[:w])} × #{fmt(r[:h])} mm"
      kieu = { 'doc' => 'toàn dọc', '0' => 'toàn ngang', '1' => '1 dọc 1 ngang (kiểu Anh)',
               '3' => '3 dọc 1 ngang', '5' => '5 dọc 1 ngang' }[r[:bond]]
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
      @busy = true
      n = r[:courses]
      js("progStart(#{n})")
      course = 0
      step = lambda do
        begin
          place(model, group.entities, r, course, mat)
          course += 1
          js("progStep(#{course}, #{n})")
          Sketchup.status_text = "Tường gạch cong: hàng #{course}/#{n}"
          if course < n
            UI.start_timer(0.01, false) { step.call }
          else
            model.commit_operation
            @busy = false
            Sketchup.status_text = ''
            model.active_view.zoom(group)
            js("progDone(#{summary(r, p['scale'].to_f).to_json})")
          end
        rescue StandardError => e
          model.abort_operation
          @busy = false
          js("progFail(#{"Lỗi khi dựng: #{e.message}".to_json})")
        end
      end
      UI.start_timer(0.05, false) { step.call }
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
      @dlg.show
    end
  end
end
