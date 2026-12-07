# encoding: UTF-8
# @name: Tính gỗ dàn tấm và khung treo
# @group: Mô hình
# @desc: Từ kích thước khối đế: vẽ hình sắp tấm gỗ + khung thanh đỡ, ra số tấm, hao hụt, khối lượng, kiểm tra thanh đỡ chịu tải; dựng vào mô hình. Có ô nhập khổ tấm.
# @version: 2.14.0
# @date: 2026-12-07
# @icon: layout-grid
# @module: PhucBoTool::TinhGoTreo
require 'json'
require 'base64'

module PhucBoTool
  module TinhGoTreo
    DIR = __dir__ unless defined?(DIR)
    PREF = 'PhucTinhGoTreo'.freeze unless defined?(PREF)
    MAX_TILES = 600 unless defined?(MAX_TILES)
    @dlg = nil unless defined?(@dlg)
    @box = nil unless defined?(@box)
    @op_open = false unless defined?(@op_open)

    def self.js(code)
      @dlg.execute_script(code) if @dlg && @dlg.visible?
    end

    def self.guard
      yield
    rescue StandardError => e
      js("note(#{e.message.to_json})")
    end

    # hộp bao CHỈ của hình thật (mặt, cạnh, ảnh, group/component lồng nhau); bỏ kích thước, chữ, đường dựng, mặt cắt...
    # vì các thứ này làm hộp bao phình ra (lỗi đo 3202×2740 thay vì 2400×1200).
    def self.geo_add(e, tr, bb)
      return if e.respond_to?(:hidden?) && e.hidden?
      if e.is_a?(Sketchup::Face) || e.is_a?(Sketchup::Edge)
        e.vertices.each { |v| bb.add(v.position.transform(tr)) }
      elsif e.is_a?(Sketchup::Image)
        b = e.bounds
        (0..7).each { |i| bb.add(b.corner(i).transform(tr)) }
      elsif e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance)
        t2 = tr * e.transformation
        e.definition.entities.each { |c| geo_add(c, t2, bb) }
      end
    end

    # đo theo TRỤC RIÊNG của khối (group/component đang chọn), kể cả khi khối bị xoay nghiêng.
    # Chọn nhiều vật hoặc hình rời thì đo theo trục X, Y, Z của mô hình (hộp bao).
    # @box = góc nhỏ nhất trong toạ độ riêng của khối (inch, đã nhân tỷ lệ) + khung (xoay + vị trí) để dựng tấm đúng hướng.
    def self.measure
      list = Sketchup.active_model.selection.to_a.select { |e| e.respond_to?(:bounds) }
      raise 'Chưa chọn vật. Chọn group hoặc component (hình rời thì Make Group trước).' if list.empty?
      inst = list.size == 1 ? list.first : nil
      inst = nil unless inst.respond_to?(:definition) && inst.respond_to?(:transformation)
      rot = 0.0
      if inst
        t = inst.transformation
        sx = t.xscale
        sy = t.yscale
        sz = t.zscale
        lb = Geom::BoundingBox.new
        inst.definition.entities.each { |c| geo_add(c, Geom::Transformation.new, lb) }
        raise 'Khối không có hình (mặt, cạnh, ảnh) để đo.' if lb.empty?
        frame = Geom::Transformation.axes(t.origin, t.xaxis.normalize, t.yaxis.normalize, t.zaxis.normalize)
        @box = { ox: lb.min.x.to_f * sx, oy: lb.min.y.to_f * sy, oz: lb.min.z.to_f * sz, frame: frame }
        dx = lb.width.to_f * sx
        dy = lb.height.to_f * sy
        dz = lb.depth.to_f * sz
        rot = Math.atan2(t.xaxis.y, t.xaxis.x) * 180.0 / Math::PI
      else
        b = Geom::BoundingBox.new
        list.each { |e| geo_add(e, Geom::Transformation.new, b) }
        raise 'Vùng chọn không có hình (mặt, cạnh, ảnh) để đo.' if b.empty?
        @box = { ox: b.min.x.to_f, oy: b.min.y.to_f, oz: b.min.z.to_f, frame: nil }
        dx = b.width.to_f
        dy = b.height.to_f
        dz = b.depth.to_f
      end
      { x: (dx * 25.4).round(2), y: (dy * 25.4).round(2), z: (dz * 25.4).round(2),
        own: !inst.nil?, rot: rot.round(1) }
    end

    # điểm trong không gian mô hình (inch) của toạ độ (u, v) trên mỗi mặt; out = hướng ra ngoài
    def self.hex_color(h, dflt)
      s = h.to_s.sub('#', '')
      return Sketchup::Color.new(*dflt) unless s =~ /\A[0-9a-fA-F]{6}\z/
      Sketchup::Color.new(s[0, 2].hex, s[2, 2].hex, s[4, 2].hex)
    end

    def self.mapper(id, o, d)
      case id
      when 'top'    then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + v, o[2] + d[2]) }, Geom::Vector3d.new(0, 0, 1)]
      when 'bottom' then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + v, o[2]) }, Geom::Vector3d.new(0, 0, -1)]
      when 'front'  then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1], o[2] + v) }, Geom::Vector3d.new(0, -1, 0)]
      when 'back'   then [->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + d[1], o[2] + v) }, Geom::Vector3d.new(0, 1, 0)]
      when 'left'   then [->(u, v) { Geom::Point3d.new(o[0], o[1] + u, o[2] + v) }, Geom::Vector3d.new(-1, 0, 0)]
      when 'right'  then [->(u, v) { Geom::Point3d.new(o[0] + d[0], o[1] + u, o[2] + v) }, Geom::Vector3d.new(1, 0, 0)]
      else raise "Mặt không biết: #{id}"
      end
    end

    # Hộp chữ nhật dựng bằng 6 mặt (không pushpull: chiều đẩy của pushpull dễ bị ngược, làm tấm chui vào trong khối)
    def self.add_box(ents, a, b)
      x0, x1 = [a[0], b[0]].minmax
      y0, y1 = [a[1], b[1]].minmax
      z0, z1 = [a[2], b[2]].minmax
      pts = [[x0, y0, z0], [x1, y0, z0], [x1, y1, z0], [x0, y1, z0], [x0, y0, z1], [x1, y0, z1], [x1, y1, z1], [x0, y1, z1]]
      c = Geom::Point3d.new((x0 + x1) / 2.0, (y0 + y1) / 2.0, (z0 + z1) / 2.0)
      [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [3, 2, 6, 7], [0, 3, 7, 4], [1, 2, 6, 5]].each do |q|
        f = ents.add_face(q.map { |i| pts[i] })
        m = Geom::Point3d.new(q.sum { |i| pts[i][0] } / 4.0, q.sum { |i| pts[i][1] } / 4.0, q.sum { |i| pts[i][2] } / 4.0)
        f.reverse! if f.normal.dot(m - c) < 0 # mặt trước luôn hướng ra ngoài
      end
    end

    # Vít: ĐẦU tròn nhô khỏi mặt tấm (nhìn thấy) + thân trụ 8 cạnh đi vào theo hướng a (vector đơn vị trục)
    # s = điểm ở mặt ngoài tấm; len = chiều dài phần thân (mm đã đổi sang inch); r = bán kính thân
    def self.add_screw(ents, s, a, len, r)
      u, v = if a[0] != 0 then [[0, 1, 0], [0, 0, 1]] elsif a[1] != 0 then [[1, 0, 0], [0, 0, 1]] else [[1, 0, 0], [0, 1, 0]] end
      n = 8
      hh = r * 1.3
      rh = r * 2.0
      ring = lambda do |t, rad|
        (0...n).map do |i|
          th = 2 * Math::PI * i / n
          c = Math.cos(th) * rad
          sn = Math.sin(th) * rad
          Geom::Point3d.new(s[0] + a[0] * t + u[0] * c + v[0] * sn, s[1] + a[1] * t + u[1] * c + v[1] * sn, s[2] + a[2] * t + u[2] * c + v[2] * sn)
        end
      end
      # Đầu vít CHÌM: mặt trên ngang mép gỗ (chỉ cao hơn 0,05 r để khỏi nhấp nháy), đầu nằm sâu vào trong tấm
      eps = r * 0.05
      h1 = ring.call(-eps, rh)
      h0 = ring.call(hh - eps, rh)
      s0 = ring.call(hh - eps, r)
      s1 = ring.call(len, r)
      mid = Geom::Point3d.new(s[0] + a[0] * len / 2, s[1] + a[1] * len / 2, s[2] + a[2] * len / 2)
      faces = [h1, s1]
      (0...n).each do |i|
        j = (i + 1) % n
        faces << [h1[i], h1[j], h0[j], h0[i]]  # cạnh đầu vít
        faces << [h0[i], h0[j], s0[j], s0[i]]  # vành dưới đầu vít
        faces << [s0[i], s0[j], s1[j], s1[i]]  # thân
      end
      faces.each do |pts|
        f = ents.add_face(pts)
        cen = Geom::Point3d.new(pts.sum(&:x) / pts.size, pts.sum(&:y) / pts.size, pts.sum(&:z) / pts.size)
        f.reverse! if f.normal.dot(cen - mid) < 0
      end
    end

    # Ghi kích thước (Dimension) lên mô hình đã dựng: tổng thể Dài/Rộng/Cao và từng tấm.
    # Số hiển thị là SỐ ĐO THẬT của hình do SketchUp tính, nên đối chiếu được với bảng trong tool.
    def self.add_dims(wrap, tbs, thick)
      return if tbs.empty?
      dg = wrap.entities.add_group
      dg.name = 'Số đo kiểm tra'
      x0 = tbs.map { |t| t[:b][0] }.min
      y0 = tbs.map { |t| t[:b][1] }.min
      z0 = tbs.map { |t| t[:b][2] }.min
      x1 = tbs.map { |t| t[:b][3] }.max
      y1 = tbs.map { |t| t[:b][4] }.max
      z1 = tbs.map { |t| t[:b][5] }.max
      off = [x1 - x0, y1 - y0, z1 - z0].max * 0.12
      e = dg.entities
      pt = ->(x, y, z) { Geom::Point3d.new(x, y, z) }
      e.add_dimension_linear(pt.call(x0, y0, z0), pt.call(x1, y0, z0), Geom::Vector3d.new(0, -off, 0))   # Dài
      e.add_dimension_linear(pt.call(x0, y0, z0), pt.call(x0, y1, z0), Geom::Vector3d.new(-off, 0, 0))   # Rộng
      e.add_dimension_linear(pt.call(x0, y0, z0), pt.call(x0, y0, z1), Geom::Vector3d.new(-off, 0, 0))   # Cao
      tbs.first(60).each do |t|
        b = t[:b]
        o = t[:out]
        ax = [0, 1, 2].select { |i| o[i] == 0 }
        oi = [0, 1, 2].find { |i| o[i] != 0 }
        plane = o[oi] > 0 ? b[3 + oi] : b[oi]
        mk = lambda do |a1v, a2v|
          q = [0, 0, 0]
          q[ax[0]] = a1v
          q[ax[1]] = a2v
          q[oi] = plane
          pt.call(*q)
        end
        ov = Geom::Vector3d.new(o[0] * thick * 3, o[1] * thick * 3, o[2] * thick * 3)
        e.add_dimension_linear(mk.call(b[ax[0]], b[ax[1]]), mk.call(b[3 + ax[0]], b[ax[1]]), ov)
        e.add_dimension_linear(mk.call(b[ax[0]], b[ax[1]]), mk.call(b[ax[0]], b[3 + ax[1]]), ov)
      end
      t = tbs.first
      b = t[:b]
      o = t[:out]
      oi = [0, 1, 2].find { |i| o[i] != 0 }
      s = [b[0], b[1], b[2]]
      en = [b[0], b[1], b[2]]
      en[oi] = b[3 + oi]
      side = [0, 1, 2].find { |i| i != oi }
      sv = [0, 0, 0]
      sv[side] = -thick * 4
      e.add_dimension_linear(pt.call(*s), pt.call(*en), Geom::Vector3d.new(*sv))                          # độ dày tấm
    end

    def self.abort_if_open(model)
      model.abort_operation if @op_open
      @op_open = false
    end

    def self.build(p)
      raise 'Bấm "Đo vật đang chọn" trước, để biết đặt tấm ở đâu.' unless @box
      n = p['N'].to_f
      n = 1.0 if n <= 0
      k = 1.0 / 25.4 / n # mm cỡ thật -> inch trong mô hình
      d = [p['L'].to_f * k, p['W'].to_f * k, p['H'].to_f * k]
      sh = p['shift'] || [0, 0, 0] # số nhập là kích thước NGOÀI: khối bên trong lùi vào bằng bề dày các tấm
      o = [@box[:ox] + sh[0].to_f * k, @box[:oy] + sh[1].to_f * k, @box[:oz] + sh[2].to_f * k]
      thick = p['st'].to_f * k
      raise 'Nhập độ dày tấm lớn hơn 0.' unless thick > 0
      bars = p['bars'] || []
      scr = p['screws'] || []
      raise "Có #{scr.size} vít, quá nhiều (tối đa 1200). Tăng khoảng cách giữa các vít." if scr.size > 1200
      total = p['faces'].map { |f| f['tiles'].size }.sum + bars.size
      raise "Có #{total} chi tiết (tấm + thanh), quá nhiều (tối đa #{MAX_TILES}). Kiểm tra tỷ lệ N và khổ tấm." if total > MAX_TILES
      model = Sketchup.active_model
      model.start_operation('Dựng tấm ốp gỗ', true)
      @op_open = true
      Sketchup.status_text = "Đang dựng #{total} tấm gỗ…"
      wrap = model.active_entities.add_group
      wrap.name = 'Ốp gỗ và khung (tool Tính gỗ)'
      frame = @box[:frame]
      count = 0
      mats = model.materials
      m_tam = mats['Gỗ tấm (tool Tính gỗ)'] || mats.add('Gỗ tấm (tool Tính gỗ)')
      m_tam.color = hex_color(p['ct'], [222, 184, 135]) if m_tam.texture.nil?
      m_kh = mats['Gỗ khung (tool Tính gỗ)'] || mats.add('Gỗ khung (tool Tính gỗ)')
      m_kh.color = hex_color(p['ck'], [184, 146, 79]) if m_kh.texture.nil?
      tbs = []
      p['faces'].each do |f|
        mp, out = mapper(f['id'], o, d)
        if f['id'] == 'top' && p['topIn']
          zb = o[2] + d[2] - (p['rec'].to_f * k) - thick # đáy tấm trên lọt giữa 4 vách
          mp = ->(u, v) { Geom::Point3d.new(o[0] + u, o[1] + v, zb) }
        end
        fg = wrap.entities.add_group
        fg.name = f['name'].to_s
        f['tiles'].each_with_index do |t, i|
          u = t['u'].to_f * k
          v = t['v'].to_f * k
          w = t['w'].to_f * k
          h = t['h'].to_f * k
          g = fg.entities.add_group
          g.name = format('%s - tấm %02d (%d x %d mm)', f['name'], i + 1, t['w'].round, t['h'].round)
          q1 = mp.call(u, v)
          q3 = mp.call(u + w, v + h)
          add_box(g.entities, q1.to_a, [q3.x + out.x * thick, q3.y + out.y * thick, q3.z + out.z * thick])
          g.material = m_tam
          tb = [[q1.x, q3.x, q3.x + out.x * thick].min, [q1.y, q3.y, q3.y + out.y * thick].min, [q1.z, q3.z, q3.z + out.z * thick].min,
                [q1.x, q3.x, q3.x + out.x * thick].max, [q1.y, q3.y, q3.y + out.y * thick].max, [q1.z, q3.z, q3.z + out.z * thick].max]
          tbs << { b: tb, out: [out.x, out.y, out.z] }
          count += 1
        end
      end
      unless bars.empty?
        bg = wrap.entities.add_group
        bg.name = 'Khung đỡ'
        bars.each_with_index do |b, i|
          x = o[0] + b['x'].to_f * k
          y = o[1] + b['y'].to_f * k
          z = o[2] + b['z'].to_f * k
          dx = b['dx'].to_f * k
          dy = b['dy'].to_f * k
          dz = b['dz'].to_f * k
          g = bg.entities.add_group
          g.name = format('%s %02d%s (%d x %d mm)', b['kind'] == 'rail' ? 'Thanh biên' : 'Thanh đỡ', i + 1, b['ln'] ? " lớp #{b['ln']}" : '', [b['dx'], b['dy']].max.round, [b['dx'], b['dy']].min.round)
          add_box(g.entities, [x, y, z], [x + dx, y + dy, z + dz])
          g.material = m_kh
          count += 1
        end
      end
      lay = p['layers'] || []
      if p['topIn'] && !lay.empty?
        lg = wrap.entities.add_group
        lg.name = 'Lớp chèn (foamex, thạch cao)'
        zc = o[2] + d[2] - (p['rec'].to_f * k)
        lay.each do |ly|
          t = ly['t'].to_f * k
          next unless t > 0
          gl = lg.entities.add_group
          gl.name = format('%s dày %s mm', ly['name'], ly['t'].to_f.round(1))
          add_box(gl.entities, [o[0], o[1], zc], [o[0] + d[0], o[1] + d[1], zc + t])
          mm = model.materials[ly['name'] + ' (tool Tính gỗ)'] || model.materials.add(ly['name'] + ' (tool Tính gỗ)')
          mm.color = ly['name'] == 'Foamex' ? Sketchup::Color.new(245, 245, 240) : Sketchup::Color.new(225, 225, 220)
          gl.material = mm
          zc += t
        end
      end
      if p['dims'] # số đo kiểm tra: kích thước tool dựng ra, do SketchUp đo từ hình thật
        begin
          add_dims(wrap, tbs, thick)
        rescue StandardError => e
          Sketchup.status_text = "Không ghi được số đo: #{e.message}"
        end
      end
      unless scr.empty?
        sg = wrap.entities.add_group
        sg.name = "Vít (#{scr.size} con)"
        m_v = mats['Vít (tool Tính gỗ)'] || mats.add('Vít (tool Tính gỗ)')
        m_v.color = Sketchup::Color.new(150, 150, 158)
        sg.material = m_v
        rad = (p['vd'].to_f > 0 ? p['vd'].to_f : 4.0) * k / 2.0
        scr.each do |sc|
          add_screw(sg.entities, [o[0] + sc['x'].to_f * k, o[1] + sc['y'].to_f * k, o[2] + sc['z'].to_f * k],
                    [sc['dx'].to_i, sc['dy'].to_i, sc['dz'].to_i], sc['len'].to_f * k, rad)
        end
      end
      if p['beside'] # đặt cụm kế bên khối đế (dọc trục X riêng của khối), không chồng lên
        gap = [d[0] * 0.1, 100.0 * k].max
        wide = p['outerL'].to_f > 0 ? p['outerL'].to_f * k : d[0] + thick * 2
        wrap.transform!(Geom::Transformation.translation([wide + gap, 0, 0]))
      end
      wrap.transform!(frame) if frame # đưa cả cụm tấm về đúng hướng nghiêng của khối
      model.commit_operation
      @op_open = false
      Sketchup.status_text = ''
      js("note(#{"Đã dựng #{count} chi tiết (tấm + thanh) trong group \"Ốp gỗ và khung\"#{p['beside'] ? ', đặt kế bên khối đế' : ''}, đã đổ vật liệu gỗ#{scr.empty? ? '' : ", #{scr.size} vít"}. Bấm Hoàn tác để bỏ.".to_json})")
    rescue StandardError => e
      abort_if_open(Sketchup.active_model)
      Sketchup.status_text = ''
      js("note(#{e.message.to_json})")
    end

    def self.save(json)
      Sketchup.write_default(PREF, 'state', Base64.strict_encode64(json.to_s))
    rescue StandardError
      nil
    end

    def self.load_state
      s = Sketchup.read_default(PREF, 'state', nil)
      s ? Base64.decode64(s).force_encoding('UTF-8') : nil
    rescue StandardError
      nil
    end

    def self.show
      return @dlg.bring_to_front if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Tính gỗ dàn tấm và khung treo', preferences_key: PREF,
                                resizable: true, width: 470, height: 780)
      @dlg.set_file(File.join(DIR, 'dialog.html'))
      @dlg.add_action_callback('measure') { |_c, _a| guard { js("measured(#{measure.to_json})") } }
      @dlg.add_action_callback('build') { |_c, json| guard { build(JSON.parse(json)) } }
      @dlg.add_action_callback('save') { |_c, json| save(json) }
      @dlg.add_action_callback('ready') do |_c, _a|
        s = load_state
        js("loadState(#{s})") if s && !s.empty?
      end
      @dlg.show
    end
  end
end
