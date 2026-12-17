# encoding: UTF-8
# @name: Khung gân và chân chống
# @group: Mô hình
# @desc: Bấm mặt tường dựng khung gân gỗ; kéo từng đường thành cây chống cho đến khi Esc.
# @version: 1.3.0
# @date: 2026-12-17
# @icon: layers
# @module: PhucBoTool::KhungGan
require 'sketchup.rb'
require 'json'

module PhucBoTool
  module KhungGan
    Z = Geom::Vector3d.new(0, 0, 1) unless defined?(Z)

    # là hàm, không phải hằng số: cập nhật tool xong là có ngay mặc định mới, khỏi tắt SketchUp
    # r_*: thông số đo trên ảnh ref, tính bằng % chiều cao tường (ước lượng từ ảnh phối cảnh)
    def self.defaults
      { 'auto' => true, 'pos' => '0, 11, 60, 100', 'flip' => false, 'pw' => 50, 'ph' => 50,
        'w' => 50, 'd' => 70, 'sp' => 600, 'rh' => 50, 'rd' => 70, 'fold' => 300, 'end' => 100, 'gap' => 100,
        'r_w' => 3.5, 'r_d' => 4.5, 'r_sp' => 45, 'r_rh' => 3.5, 'r_rd' => 5, 'r_fold' => 22, 'r_end' => 4, 'r_gap' => 4 }
    end

    def self.sizes(o, h)
      o.merge(%w[w d sp rh rd fold end gap].map { |k| [k, o['r_' + k].to_f * h / 100.0] }.to_h)
    end

    def self.opts
      saved = JSON.parse(Sketchup.read_default('PhucKhungGan', 'o3', '{}').to_s.tr("'", '"')) rescue {}
      defaults.merge(saved)
    end

    def self.save(json)
      o = defaults.merge(JSON.parse(json))
      defaults.each do |k, v|
        zero_ok = %w[fold end gap r_fold r_end r_gap].include?(k)
        o[k] = v if v.is_a?(Numeric) && (o[k].to_s.strip.empty? || o[k].to_f < 0 || (o[k].to_f == 0 && !zero_ok))
      end
      o['pos'] = defaults['pos'] if %w[undefined].include?(o['pos']) || o['pos'].to_s.strip.empty?
      Sketchup.write_default('PhucKhungGan', 'o3', JSON.generate(o).tr('"', "'"))
      o
    end

    def self.show
      @dlg.close if @dlg && @dlg.visible?
      @dlg = UI::HtmlDialog.new(dialog_title: 'Khung gân và chân chống', width: 300, height: 560, resizable: true)
      @dlg.set_file(File.join(File.dirname(__FILE__.dup.force_encoding('UTF-8')), 'dialog.html'))
      @dlg.add_action_callback('ready') { @dlg.execute_script("fill(#{JSON.generate(opts)}, #{JSON.generate(defaults)})") }
      @dlg.add_action_callback('frame') { |_, j| start_frame(save(j)) }
      @dlg.add_action_callback('prop') { |_, j| Sketchup.active_model.select_tool(PropTool.new(save(j))) }
      @dlg.show
    end

    def self.start_frame(o)
      model = Sketchup.active_model
      sel = model.selection.grep(Sketchup::Face)
      return model.select_tool(FaceTool.new(o)) if sel.empty?
      tr = Geom::Transformation.new # mặt đang chọn nằm trong ngữ cảnh đang mở: toạ độ đã là toạ độ mô hình
      build(sel.map { |f| [f, tr] }, o)
    end

    # ---------- dữ liệu mặt ----------
    # trả về nil nếu mặt không đứng
    def self.info(face, tr, flip)
      n = face.normal.transform(tr)
      n.z = 0 if n.z.abs < 0.05 * n.length
      return nil if n.z != 0 || n.length == 0
      n.normalize!
      n.reverse! if flip
      u = Z.cross(n)
      loops = face.loops.map { |l| l.vertices.map { |v| v.position.transform(tr) } }
      pts2 = loops.map { |l| l.map { |p| [p.x * u.x + p.y * u.y, p.z.to_f] } }
      ss = pts2.flatten(1).map { |a| a[0] }
      zs = pts2.flatten(1).map { |a| a[1] }
      p0 = loops[0][0]
      { face: face, n: n, u: u, c: p0.x * n.x + p0.y * n.y, loops: pts2,
        s0: ss.min, s1: ss.max, z0: zs.min, z1: zs.max }
    end

    # chọn chiều: mặt đầu tiên quay về phía đang nhìn, các mặt liền nhau theo cùng một phía
    def self.orient(list, eye, other_side)
      flips = {}
      list.each do |face, tr|
        next if flips.key?(face)
        n = face.normal.transform(tr)
        p = face.vertices[0].position.transform(tr)
        flips[face] = ((eye - p) % n) < 0
        flips[face] = !flips[face] if other_side
        queue = [face]
        until queue.empty?
          a = queue.shift
          a.edges.each do |e|
            e.faces.each do |b|
              next if flips.key?(b) || !list.any? { |f, _| f == b }
              flips[b] = e.reversed_in?(a) != e.reversed_in?(b) ? flips[a] : !flips[a]
              queue << b
            end
          end
        end
      end
      flips
    end

    def self.point(i, s, off, z)
      k = i[:c] + off
      Geom::Point3d.new(i[:u].x * s + i[:n].x * k, i[:u].y * s + i[:n].y * k, z)
    end

    def self.ends(i)
      z = i[:z0]
      [point(i, i[:s0], 0, z), point(i, i[:s1], 0, z)]
    end

    # các khoảng nằm trong mặt khi cắt theo một đường (axis 0: đường đứng tại s, 1: đường ngang tại z)
    def self.spans(loops, axis, value)
      cuts = []
      loops.each do |l|
        l.each_with_index do |a, k|
          b = l[(k + 1) % l.size]
          next unless (a[axis] > value) != (b[axis] > value)
          t = (value - a[axis]) / (b[axis] - a[axis])
          cuts << a[1 - axis] + t * (b[1 - axis] - a[1 - axis])
        end
      end
      cuts.sort.each_slice(2).select { |p| p.size == 2 && p[1] - p[0] > 0.1 }
    end

    # nối các mặt thành chuỗi: đầu phải mặt này trùng đầu trái mặt kia (trên mặt bằng)
    def self.chains(infos)
      same = ->(a, b) { Math.hypot(a.x - b.x, a.y - b.y) < 2.mm && a.z < b.z + 1000 && b.z < a.z + 1000 }
      nxt = {}
      infos.each do |a|
        nxt[a] = infos.find { |b| !b.equal?(a) && same.call(ends(a)[1], ends(b)[0]) }
      end
      followed = nxt.values.compact
      order = infos.reject { |i| followed.include?(i) } + infos
      done = []
      order.each_with_object([]) do |start, out|
        next if done.include?(start)
        chain = []
        i = start
        while i && !done.include?(i)
          chain << i
          done << i
          i = nxt[i]
        end
        out << [chain, i.equal?(chain[0])]
      end
    end

    # tan của nửa góc gấp; dương = góc lồi (thanh ngoài phải dài thêm)
    def self.miter(a, b)
      return 0.0 unless a && b
      ang = Math.acos([[a[:u] % b[:u], 1.0].min, -1.0].max)
      return 0.0 if ang > 2.6
      Math.tan(ang / 2) * ((b[:u] % a[:n]) < 0 ? 1 : -1)
    end

    # vị trí thanh ngang: % tính từ đỉnh tường (0 = sát đỉnh, 100 = sát đáy)
    def self.positions(text)
      text.to_s.split(/[,; ]+/).reject(&:empty?).map { |v| [[v.to_f, 0.0].max, 100.0].min }.uniq.sort
    end

    # vị trí thanh đứng dọc theo chuỗi mặt [mặt, s]: chia đều, tránh đứng sát góc gấp
    def self.studs(chain, o)
      w = o['w'].mm
      lens = chain.map { |i| i[:s1] - i[:s0] }
      total = lens.sum
      edge = [o['end'].mm + w / 2, total / 2].min
      count = total - 2 * edge <= w ? 1 : ((total - 2 * edge) / o['sp'].mm).ceil + 1
      found = []
      count.times do |k|
        at = count == 1 ? total / 2 : edge + (total - 2 * edge) * k / (count - 1)
        j = 0
        while j < chain.size - 1 && at > lens[j]
          at -= lens[j]
          j += 1
        end
        i = chain[j]
        room = [o['fold'].mm + w / 2, lens[j] / 2].min
        at = room if j > 0 && (i[:u] % chain[j - 1][:u]) < 0.99 && at < room
        at = lens[j] - room if j < chain.size - 1 && (i[:u] % chain[j + 1][:u]) < 0.99 && at > lens[j] - room
        s = i[:s0] + [[at, w / 2].max, lens[j] - w / 2].min
        found << [i, s] unless found.any? { |f, t| f.equal?(i) && (t - s).abs < 2 * w }
      end
      found
    end

    # ---------- dựng khối ----------
    def self.solid(ents, q, mat)
      g = ents.add_group
      mid = Geom::Point3d.new(q.map(&:x).sum / 8.0, q.map(&:y).sum / 8.0, q.map(&:z).sum / 8.0)
      [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]].each do |ix|
        f = g.entities.add_face(ix.map { |k| q[k] })
        f.reverse! if f.normal % (f.vertices[0].position - mid) < 0
      end
      g.material = mat
      g
    end

    def self.wood(model)
      m = model.materials['Go khung']
      return m if m
      m = model.materials.add('Go khung')
      m.color = Sketchup::Color.new(222, 184, 135)
      m
    end

    def self.build(list, o, chain_path = nil)
      model = Sketchup.active_model
      flips = orient(list, model.active_view.camera.eye, o['flip'])
      infos = list.map { |f, tr| info(f, tr, flips[f]) }
      skipped = infos.count(nil)
      infos.compact!
      return UI.messagebox('Chỉ dựng được trên mặt đứng (tường). Chọn lại mặt tường.') if infos.empty?
      o = sizes(o, infos.map { |i| i[:z1] - i[:z0] }.max / 1.mm) if o['auto']
      w = o['w'].mm
      d = o['d'].mm
      rh = o['rh'].mm
      rd = o['rd'].mm
      pos = positions(o['pos'])
      gap = o['gap'].mm
      # tường nằm trong group: nâng group đó lên đúng khe hở để chân thanh đứng chạm sàn cũ
      path = (chain_path || model.active_path || []).grep_v(Sketchup::Face)
      wall = gap > 0 ? path.last : nil
      model.close_active while wall && model.active_path
      model.start_operation('Khung gân', true)
      mat = wood(model)
      g = (wall ? model.entities : model.active_entities).add_group
      g.name = 'Khung gan'
      chains(infos).each do |chain, closed|
        # thanh ngang: áp sát mặt, ghép góc xiên
        chain.each_with_index do |i, k|
          prev = k > 0 ? chain[k - 1] : (closed ? chain[-1] : nil)
          nxt = chain[k + 1] || (closed ? chain[0] : nil)
          t0 = miter(prev, i)
          t1 = miter(i, nxt)
          pos.each do |pct|
            low = i[:z1] - rh - (i[:z1] - i[:z0] - rh) * pct / 100.0
            spans(i[:loops], 1, low + rh / 2).each do |a, b|
              ea = (a - i[:s0]).abs < 1.mm ? t0 * rd : 0
              eb = (b - i[:s1]).abs < 1.mm ? t1 * rd : 0
              base = [point(i, a, 0, low), point(i, b, 0, low), point(i, b + eb, rd, low), point(i, a - ea, rd, low)]
              solid(g.entities, base + base.map { |p| Geom::Point3d.new(p.x, p.y, p.z + rh) }, mat)
            end
          end
        end
        gussets(g.entities, chain, closed, o, mat)
        # thanh đứng: nằm ngoài thanh ngang, đỉnh dừng ở thanh ngang thứ hai
        studs(chain, o).each do |i, s|
          off = pos.empty? ? 0 : rd
          top = pos.size > 1 ? i[:z1] - (i[:z1] - i[:z0] - rh) * pos[1] / 100.0 : i[:z1]
          spans(i[:loops], 0, s).each do |lo, hi|
            hi = [hi, top].min
            lo -= gap if (lo - i[:z0]).abs < 1.mm
            next if hi - lo < 1.mm
            base = [point(i, s - w / 2, off, lo), point(i, s + w / 2, off, lo),
                    point(i, s + w / 2, off + d, lo), point(i, s - w / 2, off + d, lo)]
            solid(g.entities, base + base.map { |p| Geom::Point3d.new(p.x, p.y, hi) }, mat)
          end
        end
      end
      lifted = wall && lift(model, path, g, gap)
      model.commit_operation
      note = gap > 0 && !lifted && !wall ? " Tường chưa nằm trong group nên chân thanh đứng thò xuống #{(gap / 1.mm).round} mm." : ''
      Sketchup.status_text = "Đã dựng khung trên #{infos.size} mặt" + (skipped > 0 ? ", bỏ qua #{skipped} mặt không đứng" : '') + '. Ctrl+Z để hoàn tác.' + note
    end

    # nâng tường (một lần) và khung mới lên khe hở; nhớ trên group để bấm thêm mặt không nâng nữa
    def self.lift(model, path, frame, gap)
      wall = path.last
      return true if wall.get_attribute('PhucKhungGan', 'lifted')
      parent = path[0...-1].reduce(Geom::Transformation.new) { |t, i| t * i.transformation }
      ents = path.size > 1 ? path[-2].definition.entities : model.entities
      up = Geom::Vector3d.new(0, 0, gap).transform(parent.inverse)
      ents.transform_entities(Geom::Transformation.translation(up), wall)
      wall.set_attribute('PhucKhungGan', 'lifted', true)
      model.entities.transform_entities(Geom::Transformation.translation([0, 0, gap]), frame)
      true
    end

    # miếng tam giác ở góc lõm, hai cao độ như ảnh ref (giữa mỗi khoang)
    def self.gussets(ents, chain, closed, o, mat)
      pairs = chain.each_cons(2).to_a
      pairs << [chain[-1], chain[0]] if closed && chain.size > 2
      pairs.each do |a, b|
        next unless (b[:u] % a[:n]) > 0.42 # gấp lõm từ khoảng 25 độ
        h = a[:z1] - a[:z0]
        leg = [h * 0.16, (a[:s1] - a[:s0]) / 2, (b[:s1] - b[:s0]) / 2].min
        [0.32, 0.8].each do |k|
          z = a[:z1] - h * k
          tri = [point(a, a[:s1], 0, z), point(a, a[:s1] - leg, 0, z), point(b, b[:s0] + leg, 0, z)]
          g = ents.add_group
          f = g.entities.add_face(tri)
          f.reverse! if f.normal.z < 0
          f.pushpull(o['rh'].mm * 0.6)
          g.material = mat
        end
      end
    end

    # tiết diện w × h chạy từ a đến b; đầu thấp cắt phẳng theo nền
    def self.strut(model, a, b, o)
      v = b - a
      return if v.length < 10.mm
      v.normalize!
      side = v.cross(Z)
      side = Geom::Vector3d.new(1, 0, 0) if side.length < 0.001
      side.normalize!
      up = side.cross(v).normalize
      hw = o['pw'].mm / 2
      hh = o['ph'].mm / 2
      ring = lambda do |p|
        [[-hw, -hh], [hw, -hh], [hw, hh], [-hw, hh]].map do |x, y|
          Geom::Point3d.new(p.x + side.x * x + up.x * y, p.y + side.y * x + up.y * y, p.z + side.z * x + up.z * y)
        end
      end
      low = a.z < b.z ? a : b
      qa = ring.call(a)
      qb = ring.call(b)
      if v.z.abs > 0.3
        (low.equal?(a) ? qa : qb).map! do |p|
          t = (low.z - p.z) / v.z
          Geom::Point3d.new(p.x + v.x * t, p.y + v.y * t, low.z)
        end
      end
      model.start_operation('Cây chống', true)
      solid(model.active_entities, qa + qb, wood(model)).name = 'Cay chong'
      model.commit_operation
    end

    class FaceTool
      def initialize(o)
        @o = o
      end

      def activate
        Sketchup.status_text = 'Khung gân: bấm vào mặt tường. Esc để thoát.'
      end

      def resume(_view)
        activate
      end

      def onLButtonDown(_flags, x, y, view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        face = ph.picked_face
        return UI.beep unless face
        i = (0...ph.count).find { |k| ph.leaf_at(k) == face }
        tr = i ? ph.transformation_at(i) : Geom::Transformation.new
        path = i ? ph.path_at(i).grep_v(Sketchup::Edge).grep_v(Sketchup::Face) : []
        open = view.model.active_path || []
        path = open + (path - open)
        KhungGan.build([[face, tr]], @o, path)
      end

      def onCancel(_reason, view)
        view.model.select_tool(nil)
      end
    end

    class PropTool
      def initialize(o)
        @o = o
      end

      def activate
        @ip = Sketchup::InputPoint.new
        @from = Sketchup::InputPoint.new
        @a = nil
        hint
      end

      def resume(view)
        hint
        view.invalidate
      end

      def deactivate(view)
        view.invalidate
      end

      def hint
        Sketchup.status_text = @a ? 'Cây chống: bấm (hoặc thả chuột) ở đầu kia. Esc để thoát.' : 'Cây chống: bấm hoặc kéo từ điểm đầu. Esc để thoát.'
      end

      def pick(view, x, y)
        @a ? @ip.pick(view, x, y, @from) : @ip.pick(view, x, y)
        view.tooltip = @ip.tooltip
        view.invalidate
      end

      def onMouseMove(_flags, x, y, view)
        pick(view, x, y)
      end

      def onLButtonDown(_flags, x, y, view)
        pick(view, x, y)
        return finish(view) if @a
        @a = @ip.position
        @from.copy!(@ip)
        @down = [x, y]
        hint
      end

      def onLButtonUp(_flags, x, y, view)
        return unless @a && @down && Math.hypot(x - @down[0], y - @down[1]) > 10
        pick(view, x, y)
        finish(view)
      end

      def finish(view)
        KhungGan.strut(view.model, @a, @ip.position, @o)
        @a = @down = nil
        hint
        view.invalidate
      end

      def onCancel(_reason, view)
        view.model.select_tool(nil)
      end

      def draw(view)
        @ip.draw(view) if @ip.valid?
        return unless @a
        view.line_width = 2
        view.drawing_color = 'orange'
        view.draw(GL_LINES, [@a, @ip.position])
      end

      def getExtents
        bb = Geom::BoundingBox.new
        bb.add(@a) if @a
        bb.add(@ip.position) if @ip && @ip.valid?
        bb
      end
    end
  end
end
