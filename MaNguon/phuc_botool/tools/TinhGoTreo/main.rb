# encoding: UTF-8
# @name: Tính gỗ dàn tấm và khung treo
# @group: Mô hình
# @desc: Từ kích thước khối đế: vẽ hình sắp tấm gỗ + khung thanh đỡ, ra số tấm, hao hụt, khối lượng, kiểm tra thanh đỡ chịu tải; dựng vào mô hình. Có ô nhập khổ tấm.
# @version: 2.21.1
# @date: 2026-12-07
# @icon: layout-grid
# @module: PhucBoTool::TinhGoTreo
require 'json'
require 'base64'
require 'cgi'
require 'zlib'
require 'tmpdir'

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

    # Dàn phẳng: mỗi chi tiết (tấm, thanh, lớp chèn) nằm phẳng trên mặt đất, xếp thẳng một hàng, kèm tên + kích thước
    def self.build_flat(p)
      raise 'Bấm "Đo vật đang chọn" trước, để biết đặt hàng chi tiết ở đâu.' unless @box
      n = p['N'].to_f
      n = 1.0 if n <= 0
      k = 1.0 / 25.4 / n
      d = [p['L'].to_f * k, p['W'].to_f * k, p['H'].to_f * k]
      sh = p['shift'] || [0, 0, 0]
      o = [@box[:ox] + sh[0].to_f * k, @box[:oy] + sh[1].to_f * k, @box[:oz] + sh[2].to_f * k]
      thick = p['st'].to_f * k
      raise 'Nhập độ dày tấm lớn hơn 0.' unless thick > 0
      items = [] # {name, l, w, t, mat} đơn vị mm cỡ thật
      p['faces'].each do |f|
        f['tiles'].each_with_index do |t, i|
          items << { name: format('%s - tấm %02d', f['name'], i + 1), l: t['w'].to_f, w: t['h'].to_f, t: p['st'].to_f, mat: :tam }
        end
      end
      (p['bars'] || []).each_with_index do |b, i|
        dx = b['dx'].to_f
        dy = b['dy'].to_f
        items << { name: format('%s %02d%s', b['kind'] == 'rail' ? 'Thanh biên' : 'Thanh đỡ', i + 1, b['ln'] ? " lớp #{b['ln']}" : ''),
                   l: [dx, dy].max, w: b['dz'].to_f, t: [dx, dy].min, mat: :khung }
      end
      if p['topIn']
        (p['layers'] || []).each do |ly|
          next unless ly['t'].to_f > 0
          items << { name: ly['name'].to_s, l: p['L'].to_f, w: p['W'].to_f, t: ly['t'].to_f, mat: :lop }
        end
      end
      raise 'Chưa có chi tiết nào để dàn.' if items.empty?
      raise "Có #{items.size} chi tiết, quá nhiều (tối đa #{MAX_TILES})." if items.size > MAX_TILES
      model = Sketchup.active_model
      model.start_operation('Dàn phẳng các cấu kiện', true)
      @op_open = true
      Sketchup.status_text = "Đang dàn #{items.size} chi tiết…"
      mats = model.materials
      m_tam = mats['Gỗ tấm (tool Tính gỗ)'] || mats.add('Gỗ tấm (tool Tính gỗ)')
      m_tam.color = hex_color(p['ct'], [222, 184, 135]) if m_tam.texture.nil?
      m_kh = mats['Gỗ khung (tool Tính gỗ)'] || mats.add('Gỗ khung (tool Tính gỗ)')
      m_kh.color = hex_color(p['ck'], [184, 146, 79]) if m_kh.texture.nil?
      m_lop = mats['Lớp chèn (tool Tính gỗ)'] || mats.add('Lớp chèn (tool Tính gỗ)')
      m_lop.color = Sketchup::Color.new(235, 235, 228) if m_lop.texture.nil?
      row = model.active_entities.add_group
      row.name = 'Dàn phẳng cấu kiện (tool Tính gỗ)'
      txth = 40.0 * k        # chiều cao chữ nhãn
      dimo = 110.0 * k       # khoảng cách đường kích thước tới mép chi tiết
      gapy = 420.0 * k       # khoảng trống giữa hai chi tiết (đủ chỗ cho số đo và nhãn, không đè nhau)
      y = 0.0
      pt = ->(a, b, c) { Geom::Point3d.new(a, b, c) }
      prev = nil
      items.each_with_index do |it, i|
        l = it[:l] * k
        w = it[:w] * k
        t = it[:t] * k
        y -= 450.0 * k if prev && prev != it[:mat] # cách riêng giữa các nhóm (tấm, khung, lớp chèn)
        prev = it[:mat]
        y -= w # đáy chi tiết nằm ở y; xếp từ trên xuống, canh thẳng mép trái
        g = row.entities.add_group
        g.name = format('%02d. %s (%d x %d x %s mm)', i + 1, it[:name], it[:l].round, it[:w].round, it[:t].round(1))
        add_box(g.entities, [0, y, 0], [l, y + w, t])
        g.material = it[:mat] == :khung ? m_kh : (it[:mat] == :lop ? m_lop : m_tam)
        begin # số đo: dài nằm dưới chi tiết, rộng nằm bên phải
          row.entities.add_dimension_linear(pt.call(0, y, t), pt.call(l, y, t), Geom::Vector3d.new(0, -dimo, 0))
          row.entities.add_dimension_linear(pt.call(l, y, t), pt.call(l, y + w, t), Geom::Vector3d.new(dimo, 0, 0))
        rescue StandardError
          nil
        end
        begin # nhãn một dòng nằm ngay trên chi tiết
          tg = row.entities.add_group
          tg.name = "Nhãn #{i + 1}"
          tg.entities.add_3d_text(format('%02d  %s   %d x %d x %s mm', i + 1, it[:name], it[:l].round, it[:w].round, it[:t].round(1)), 0, 'Arial', false, false, txth, 0.0, 0.0, true, 0.0)
          tg.transform!(Geom::Transformation.translation([0, y + w + txth * 0.6, 0]))
        rescue StandardError
          nil
        end
        y -= gapy
      end
      outer_w = p['outerW'].to_f > 0 ? p['outerW'].to_f * k : d[1]
      row.transform!(Geom::Transformation.translation([o[0], o[1] - outer_w - 1200.0 * k - 0.0, o[2]]))
      row.transform!(@box[:frame]) if @box[:frame]
      model.commit_operation
      @op_open = false
      Sketchup.status_text = ''
      js("note(#{"Đã dàn phẳng #{items.size} chi tiết thành các hàng song song (canh thẳng mép trái, xếp từ trên xuống, cách nhau rộng để số đo không đè nhau), đặt phía trước khối đế; mỗi chi tiết có nhãn tên và số đo dài, rộng. Bấm Hoàn tác để bỏ.".to_json})")
    rescue StandardError => e
      abort_if_open(Sketchup.active_model)
      Sketchup.status_text = ''
      js("note(#{e.message.to_json})")
    end


    # ---- Xuất báo giá: .xlsx (tự ghi zip kiểu stored, không cần gem) và trang HTML để in thành PDF ----
    def self.zip_store(files)
      out = ''.b
      cen = ''.b
      files.each do |name, data|
        data = data.dup.force_encoding('BINARY')
        nm = name.dup.force_encoding('BINARY')
        crc = Zlib.crc32(data)
        off = out.bytesize
        out << [0x04034b50, 20, 0, 0, 0x21, 0, crc, data.bytesize, data.bytesize, nm.bytesize, 0].pack('VvvvvvVVVvv') << nm << data
        cen << [0x02014b50, 20, 20, 0, 0, 0, 0x21, crc, data.bytesize, data.bytesize, nm.bytesize, 0, 0, 0, 0, 0, off].pack('VvvvvvvVVVvvvvvVV') << nm
      end
      out << cen << [0x06054b50, 0, 0, files.size, files.size, cen.bytesize, out.bytesize - cen.bytesize, 0].pack('VvvvvVVv')
      out
    end

    def self.xlsx_bytes(q)
      esc = ->(s) { CGI.escapeHTML(s.to_s) }
      col = %w[A B C D E F G H]
      rows = []
      rows << [[0, q['title'], 1]]
      rows << [[0, "Ngày #{q['date']}. Giá chưa VAT trừ khi có dòng VAT. Chỗ trống đơn giá = chưa nhập giá.", 0]]
      rows << []
      rows << %w[STT Linh\ kiện Kích\ thước Số\ lượng Đơn\ vị Đơn\ giá Thành\ tiền Ghi\ chú].each_with_index.map { |t, i| [i, t, 1] }
      first = rows.size + 1
      q['rows'].each do |r|
        n = rows.size + 1
        case r['k']
        when 'g' then rows << [[1, r['ten'], 1]]
        when 's' then rows << [[1, r['ten'], 0], [2, r['kt'], 0], [7, r['gc'], 0]]
        else
          cells = [[0, r['stt'], 0], [1, r['ten'], 0], [2, r['kt'], 0], [3, r['sl'], 0], [4, r['dv'], 0]]
          cells << [5, r['dg'].to_f.round, 2] unless r['dg'].nil?
          cells << [6, r['tt'].to_f.round, 3, r['dg'].nil? ? nil : "D#{n}*F#{n}"]
          cells << [7, r['gc'], 0]
          rows << cells
        end
      end
      last = rows.size
      n = last + 1
      rows << [[5, 'Cộng', 1], [6, q['sub'].to_f.round, 3, "SUM(G#{first}:G#{last})"]]
      rows << [[5, "VAT #{q['vatPct']}%", 0], [6, q['vat'].to_f.round, 3, "G#{n}*#{q['vatPct'].to_f}/100"]] if q['vatPct'].to_f > 0
      rows << [[5, "#{q['label'] || 'TỔNG'} (đồng)", 1], [6, q['total'].to_f.round, 3, q['vatPct'].to_f > 0 ? "G#{n}+G#{n + 1}" : "G#{n}"]]
      rows << []
      q['kgs'].to_a.each { |x| rows << [[5, "Khối lượng #{x['ten'].downcase} (kg)", 0], [6, x['kg'].to_f.round(1), 0]] }
      rows << [[5, 'TỔNG KHỐI LƯỢNG (kg)', 1], [6, q['kg'].to_f.round(1), 1]]
      cols = '<cols><col min="1" max="1" width="6" customWidth="1"/><col min="2" max="2" width="34" customWidth="1"/><col min="3" max="3" width="22" customWidth="1"/><col min="4" max="5" width="9" customWidth="1"/><col min="6" max="7" width="15" customWidth="1"/><col min="8" max="8" width="44" customWidth="1"/></cols>'
      xlsx_pack('Bao gia', rows, cols)
    end

    # Ghi một sheet thành file .xlsx. cells: [cột(0..), giá trị, kiểu(0..5), công thức hoặc nil]
    def self.xlsx_pack(sheet_name, rows, cols)
      esc = ->(s) { CGI.escapeHTML(s.to_s) }
      col = %w[A B C D E F G H I J]
      sd = rows.each_with_index.map do |cells, ri|
        cs = cells.map do |c|
          ref = "#{col[c[0]]}#{ri + 1}"
          st = c[2]
          if c[3] && !c[1].is_a?(Numeric)
            "<c r=\"#{ref}\" s=\"#{st}\" t=\"str\"><f>#{esc.call(c[3])}</f><v>#{esc.call(c[1])}</v></c>"
          elsif c[1].is_a?(Numeric)
            f = c[3] ? "<f>#{esc.call(c[3])}</f>" : ''
            "<c r=\"#{ref}\" s=\"#{st}\">#{f}<v>#{c[1]}</v></c>"
          else
            "<c r=\"#{ref}\" s=\"#{st}\" t=\"inlineStr\"><is><t xml:space=\"preserve\">#{esc.call(c[1])}</t></is></c>"
          end
        end.join
        "<row r=\"#{ri + 1}\">#{cs}</row>"
      end.join
      xml = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      files = []
      files << ['[Content_Types].xml', xml + '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>']
      files << ['_rels/.rels', xml + '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>']
      files << ['xl/workbook.xml', xml + '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="' + sheet_name + '" sheetId="1" r:id="rId1"/></sheets><calcPr fullCalcOnLoad="1"/></workbook>']
      files << ['xl/_rels/workbook.xml.rels', xml + '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>']
      files << ['xl/styles.xml', xml + '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="1"><numFmt numFmtId="164" formatCode="#,##0"/></numFmts><fonts count="2"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font></fonts><fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="6"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="164" fontId="1" fillId="0" borderId="0" xfId="0" applyNumberFormat="1" applyFont="1"/><xf numFmtId="2" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/></cellXfs></styleSheet>']
      files << ['xl/worksheets/sheet1.xml', xml + '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">' + cols + '<sheetData>' + sd + '</sheetData></worksheet>']
      zip_store(files.map { |n2, d| [n2, d.dup.force_encoding('UTF-8')] })
    end

    def self.quote_html(q)
      e = ->(s) { CGI.escapeHTML(s.to_s) }
      mn = ->(x) { x.to_f.round.to_s.reverse.scan(/\d{1,3}/).join('.').reverse }
      body = q['rows'].map do |r|
        case r['k']
        when 'g' then "<tr class=g><td colspan=7>#{e.call(r['ten'])}</td></tr>"
        when 's' then "<tr class=s><td></td><td>#{e.call(r['ten'])}</td><td>#{e.call(r['kt'])}</td><td colspan=4>#{e.call(r['gc'])}</td></tr>"
        else "<tr><td>#{r['stt']}</td><td>#{e.call(r['ten'])}</td><td>#{e.call(r['kt'])}</td><td class=n>#{r['sl']} #{e.call(r['dv'])}</td><td class=n>#{r['dg'].nil? ? '—' : mn.call(r['dg'])}</td><td class=n>#{mn.call(r['tt'])}</td><td>#{e.call(r['gc'])}</td></tr>"
        end
      end.join
      vat = q['vatPct'].to_f > 0 ? "<tr><td colspan=5 class=n>VAT #{q['vatPct']}%</td><td class=n>#{mn.call(q['vat'])}</td><td></td></tr>" : ''
      kgrows = q['kgs'].to_a.map { |x| "<tr><td colspan=5 class=n>Khối lượng #{e.call(x['ten'].downcase)} (kg)</td><td class=n>#{x['kg'].to_f.round(1)}</td><td></td></tr>" }.join
      miss = q['miss'].to_a.empty? ? '' : "<p class=w>Thiếu đơn giá: #{e.call(q['miss'].join(', '))}. Các mục này đang tính 0 đồng.</p>"
      <<~HTML
        <!doctype html><html lang="vi"><head><meta charset="utf-8"><title>#{e.call(q['title'])}</title>
        <style>body{font:13px/1.4 "Segoe UI",Arial,sans-serif;margin:24px;color:#000;-webkit-print-color-adjust:exact;print-color-adjust:exact}h1{font-size:18px;margin:0 0 4px}table{border-collapse:collapse;width:100%;margin-top:10px}
        td,th{border:1px solid #000;padding:4px 7px;vertical-align:top}th{background:#fff;text-align:left;border-bottom:2px solid #000}.n{text-align:right;white-space:nowrap}.g td{background:#fff;font-weight:700;border-top:2px solid #000}.s td{color:#000;font-size:12px;font-style:italic}.w{color:#000;font-weight:700}
        @media print{body{margin:10mm}}</style></head><body><h1>#{e.call(q['title'])}</h1><div>Ngày #{e.call(q['date'])}. Giá chưa VAT trừ khi có dòng VAT.</div>
        <table><tr><th>STT</th><th>Linh kiện</th><th>Kích thước</th><th>Số lượng</th><th>Đơn giá</th><th>Thành tiền</th><th>Ghi chú</th></tr>#{body}
        <tr><td colspan=5 class=n><b>Cộng</b></td><td class=n><b>#{mn.call(q['sub'])}</b></td><td></td></tr>#{vat}
        <tr><td colspan=5 class=n><b>#{e.call(q['label'] || 'TỔNG')} (đồng)</b></td><td class=n><b>#{mn.call(q['total'])}</b></td><td></td></tr>#{kgrows}<tr><td colspan=5 class=n><b>TỔNG KHỐI LƯỢNG (kg)</b></td><td class=n><b>#{q['kg'].to_f.round(1)}</b></td><td>Chưa tính vít, foamex, thạch cao</td></tr></table>#{miss}
        <p style="color:#000;font-size:12px">Lập bằng tool Tính gỗ (Bộ Tool SketchUp). Đơn giá do người dùng nhập hoặc lấy từ bảng giá có ghi nguồn; khối lượng và kích thước tính từ mô hình.</p>
        <script>window.onload=function(){setTimeout(function(){window.print()},500)}</script></body></html>
      HTML
    end

    def self.open_drawing(html)
      path = File.join(Dir.tmpdir, "BanVeLap_TinhGo_#{Time.now.strftime('%Y%m%d_%H%M')}.html")
      File.write(path, html.to_s, encoding: 'UTF-8')
      UI.openURL('file:///' + path.tr('\\', '/').sub(%r{^/}, ''))
      js("quoteDone(#{"Đã mở bản vẽ trong trình duyệt (file #{path}). Hộp In hiện ra: chọn Lưu thành PDF, khổ A3 ngang.".to_json})")
    end

    def self.export_check(d)
      stamp = Time.now.strftime('%Y%m%d_%H%M')
      dir = File.join(ENV['USERPROFILE'] || Dir.home, 'Desktop')
      path = UI.savepanel('Lưu Excel kiểm tra số liệu', File.directory?(dir) ? dir : Dir.home, "KiemTra_TinhGo_#{stamp}.xlsx")
      return js("quoteDone(#{'Đã hủy, chưa lưu.'.to_json})") unless path
      path += '.xlsx' unless path.downcase.end_with?('.xlsx')
      cols = '<cols><col min="1" max="1" width="38" customWidth="1"/><col min="2" max="8" width="15" customWidth="1"/><col min="9" max="9" width="40" customWidth="1"/></cols>'
      File.binwrite(path, xlsx_pack('Kiem tra', d['rows'], cols))
      js("quoteDone(#{"Đã lưu Excel kiểm tra: #{path}".to_json})")
    end

    def self.export_quote(d)
      q = d['q']
      stamp = Time.now.strftime('%Y%m%d_%H%M')
      if d['kind'] == 'xlsx'
        dir = File.join(ENV['USERPROFILE'] || Dir.home, 'Desktop')
        path = UI.savepanel('Lưu báo giá Excel', File.directory?(dir) ? dir : Dir.home, "BaoGia_TinhGo_#{stamp}.xlsx")
        return js("quoteDone(#{'Đã hủy, chưa lưu.'.to_json})") unless path
        path += '.xlsx' unless path.downcase.end_with?('.xlsx')
        File.binwrite(path, xlsx_bytes(q))
        js("quoteDone(#{"Đã lưu Excel: #{path}".to_json})")
      else
        path = File.join(Dir.tmpdir, "BaoGia_TinhGo_#{stamp}.html")
        File.write(path, quote_html(q), encoding: 'UTF-8')
        UI.openURL('file:///' + path.tr('\\', '/').sub(%r{^/}, ''))
        js("quoteDone(#{"Đã mở trang báo giá trong trình duyệt (file #{path}). Hộp thoại In hiện ra: chọn Lưu thành PDF.".to_json})")
      end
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
      @dlg.add_action_callback('buildFlat') { |_c, json| guard { build_flat(JSON.parse(json)) } }
      @dlg.add_action_callback('exportCheck') { |_c, json| guard { export_check(JSON.parse(json)) } }
      @dlg.add_action_callback('save') { |_c, json| save(json) }
      @dlg.add_action_callback('openDrawing') { |_c, html| guard { open_drawing(html) } }
      @dlg.add_action_callback('exportQuote') { |_c, json| guard { export_quote(JSON.parse(json)) } }
      @dlg.add_action_callback('ready') do |_c, _a|
        s = load_state
        js("loadState(#{s && !s.empty? ? s : 'null'})")
      end
      @dlg.show
    end
  end
end
