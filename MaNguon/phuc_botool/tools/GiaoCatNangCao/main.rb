# encoding: UTF-8
# @name: Giao cắt nâng cao
# @group: Mô hình
# @keywords: giao, cắt, intersect, subtract, solid tools, khoét lỗ, split, chia, phần giao, không cần solid, boolean
# @desc: Chọn ngay trong tool: A (vật bị cắt) và B (vật dùng để cắt), tô xanh/cam. Khoét lỗ + đường giao (A, B giữ nguyên), đâm thủng, A cắt bởi B, giữ phần giao, chia A theo B; không cần vật là solid.
# @version: 1.3.3
# @date: 2026-12-19
# @icon: scissors
# @module: PhucBoTool::GiaoCatNangCao
require 'json'
load File.join(__dir__, 'core.rb')
load File.expand_path('../../mot_lan.rb', __dir__)

module PhucBoTool
  module GiaoCatNangCao
    TAG = 'PhucGiaoCat'.freeze unless defined?(TAG)
    PREF = 'PhucGiaoCat'.freeze unless defined?(PREF)
    MAX_TRI = 150_000 unless defined?(MAX_TRI)
    MAX_DRAW = 25_000 unless defined?(MAX_DRAW) # số cạnh tối đa vẽ tô màu mỗi vật
    GAP = 500 / 25.4 unless defined?(GAP)       # khe giữa kết quả và vật gốc (500 mm)
    COL_A = [30, 110, 255] unless defined?(COL_A)
    COL_B = [255, 130, 0] unless defined?(COL_B)
    # Danh sách kiểu là HÀM (không phải hằng số): `unless defined?` giữ bản cũ khi cập nhật nóng và làm thẻ mới không bấm được.
    def self.modes
      %w[hole pierce edges cut inter split]
    end
    @dlg = nil unless defined?(@dlg)
    @tool = nil unless defined?(@tool)
    @items = { 'a' => [], 'b' => [] } unless defined?(@items)
    @slot = 'a' unless defined?(@slot)
    @mode = 'hole' unless defined?(@mode)
    @opt = { 'walls' => true, 'where' => 'side', 'keep_old' => false, 'khe' => 5 } unless defined?(@opt)
    @msg = '' unless defined?(@msg)
    @busy = false unless defined?(@busy)
    @prev = nil unless defined?(@prev)
    @draw_cache = {} unless defined?(@draw_cache)

    def self.model
      Sketchup.active_model
    end

    # ---------- duyệt hình học ----------
    def self.item_ok?(e)
      e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance) || e.is_a?(Sketchup::Face)
    end

    def self.visible?(e)
      return false if e.respond_to?(:hidden?) && e.hidden?
      return false if e.respond_to?(:layer) && e.layer && !e.layer.visible?
      true
    end

    # gọi block(entity, transformation) cho mọi Face hoặc Edge (kiểu `want`) trong vật, kể cả group lồng nhau
    def self.walk(item, want, tr = Geom::Transformation.new, &blk)
      if item.is_a?(Sketchup::Face)
        want == Sketchup::Face ? blk.call(item, tr) : item.edges.each { |e| blk.call(e, tr) }
        return
      end
      sub = item.is_a?(Sketchup::Group) ? item.entities : item.definition.entities
      walk_ents(sub, want, tr * item.transformation, &blk)
    end

    def self.walk_ents(ents, want, tr, &blk)
      ents.each do |e|
        next unless visible?(e)
        case e
        when want then blk.call(e, tr)
        when Sketchup::Group then walk_ents(e.entities, want, tr * e.transformation, &blk)
        when Sketchup::ComponentInstance then walk_ents(e.definition.entities, want, tr * e.transformation, &blk)
        end
      end
    end

    def self.pt(p)
      [p.x.to_f, p.y.to_f, p.z.to_f]
    end

    # tam giác (toạ độ của ngữ cảnh đang mở) của các vật
    def self.tris_of(items, limit = MAX_TRI)
      out = []
      items.each do |it|
        walk(it, Sketchup::Face) do |f, tr|
          m = f.mesh(0)
          ps = (1..m.count_points).map { |i| pt(m.point_at(i).transform(tr)) }
          m.polygons.each { |poly| out << poly.map { |i| ps[i.abs - 1] } }
          raise "Quá nhiều mặt (hơn #{limit} tam giác). Hãy chọn vật nhỏ hơn." if out.size > limit
        end
      end
      out
    end

    def self.label(it)
      case it
      when Sketchup::Group then it.name.to_s.empty? ? 'Group' : "Group “#{it.name}”"
      when Sketchup::ComponentInstance then "Component “#{it.definition.name}”"
      else 'Mặt'
      end
    end

    def self.same?(a, b)
      a.respond_to?(:entityID) && b.respond_to?(:entityID) && a.entityID == b.entityID
    end

    # ---------- vẽ tô màu (cạnh của A, B trong khung nhìn) ----------
    def self.draw_data(it)
      key = it.entityID
      @draw_cache[key] ||= begin
        tw = model.edit_transform
        pts = []
        n = 0
        walk(it, Sketchup::Edge) do |e, tr|
          next if n > MAX_DRAW
          n += 1
          t = tw * tr
          pts << e.start.position.transform(t) << e.end.position.transform(t)
        end
        bb = Geom::BoundingBox.new
        bb.add(it.bounds.min.transform(tw), it.bounds.max.transform(tw))
        { pts: n > MAX_DRAW ? [] : pts, bb: bb }
      end
    end

    def self.box_lines(bb)
      c = (0..7).map { |i| bb.corner(i) }
      [[0, 1], [1, 3], [3, 2], [2, 0], [4, 5], [5, 7], [7, 6], [6, 4], [0, 4], [1, 5], [2, 6], [3, 7]].flat_map { |a, b| [c[a], c[b]] }
    end

    # ---------- trạng thái ----------
    def self.counts(key)
      its = @items[key]
      names = its.first(3).map { |i| label(i) }
      names << "… (+#{its.size - 3})" if its.size > 3
      { n: its.size, names: names }
    end

    def self.push
      return unless @dlg
      h = { a: counts('a'), b: counts('b'), slot: @slot, mode: @mode, opt: @opt, msg: @msg, busy: @busy }
      @dlg.execute_script("st(#{h.to_json})")
    rescue StandardError
      nil
    end

    def self.note(text)
      @msg = text
      Sketchup.status_text = text
      push
    end

    def self.save_opts
      Sketchup.write_default(PREF, 'o', @opt.to_json.gsub('"', "'"))
      Sketchup.write_default(PREF, 'mode13', @mode)
    end

    def self.load_opts
      s = Sketchup.read_default(PREF, 'o', '').to_s
      @opt.merge!(JSON.parse(s.tr("'", '"'))) unless s.empty?
      @mode = 'hole' unless @dlg && @dlg.visible? # luôn mở với kiểu khuyên dùng, không nhớ thẻ lần trước
    rescue StandardError
      nil
    end

    def self.invalidate
      @draw_cache = {}
      @prev = nil
      model.active_view.invalidate
    end

    def self.pick_item(e, key, replace)
      return unless item_ok?(e)
      other = key == 'a' ? 'b' : 'a'
      @items[other].delete_if { |x| same?(x, e) } # một vật không thể vừa là A vừa là B
      list = @items[key]
      if list.any? { |x| same?(x, e) }
        list.delete_if { |x| same?(x, e) }
      elsif replace
        @items[key] = [e]
      else
        list << e
      end
      @prev = nil
      note('')
    end

    def self.clear(key)
      @items[key] = []
      invalidate
      note('')
    end

    def self.swap
      @items['a'], @items['b'] = @items['b'], @items['a']
      invalidate
      note('Đã đổi: A ↔ B.')
    end

    # ---------- công cụ chọn trong khung nhìn ----------
    class Picker
      def activate
        @hover = nil
        @ctx = GiaoCatNangCao.model.active_path
        status
      end

      def deactivate(view)
        view.invalidate
      end

      def resume(view)
        status
        view.invalidate
      end

      def status
        who = GiaoCatNangCao.slot_name
        Sketchup.status_text = "Bấm vật cần chọn làm #{who}. Giữ Shift để thêm nhiều vật. Bấm lại vật đã chọn để bỏ."
      end

      def onCancel(_r, view)
        @hover = nil
        view.invalidate
      end

      def check_ctx(view)
        path = GiaoCatNangCao.model.active_path
        return if (path || []).map(&:entityID) == (@ctx || []).map(&:entityID)
        @ctx = path
        GiaoCatNangCao.reset_all('Bạn vào/ra group khác nên danh sách A, B đã được làm lại.')
        view.invalidate
      end

      def onMouseMove(_f, x, y, view)
        check_ctx(view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        e = ph.best_picked
        e = nil unless GiaoCatNangCao.item_ok?(e)
        unless (e && @hover && GiaoCatNangCao.same?(e, @hover)) || (e.nil? && @hover.nil?)
          @hover = e
          view.tooltip = e ? "Bấm: chọn #{GiaoCatNangCao.label(e)} làm #{GiaoCatNangCao.slot_name}" : ''
          view.invalidate
        end
      end

      def onLButtonDown(flags, x, y, view)
        ph = view.pick_helper
        ph.do_pick(x, y)
        e = ph.best_picked
        return unless GiaoCatNangCao.item_ok?(e)
        shift = (flags & CONSTRAIN_MODIFIER_MASK) != 0
        GiaoCatNangCao.picked(e, shift)
        view.invalidate
      end

      def draw(view)
        view.line_width = 3
        view.line_stipple = ''
        { 'a' => GiaoCatNangCao::COL_A, 'b' => GiaoCatNangCao::COL_B }.each do |k, col|
          GiaoCatNangCao.items(k).each do |it|
            next unless it.valid?
            d = GiaoCatNangCao.draw_data(it)
            c = Sketchup::Color.new(*col)
            view.drawing_color = c
            view.draw(GL_LINES, d[:pts]) unless d[:pts].empty?
            view.line_stipple = '-'
            view.line_width = 2
            view.draw(GL_LINES, GiaoCatNangCao.box_lines(d[:bb]))
            view.line_stipple = ''
            view.line_width = 3
            next unless view.respond_to?(:draw_text)
            sp = view.screen_coords(d[:bb].center)
            view.draw_text(Geom::Point3d.new(sp.x - 6, sp.y - 30, 0), k.upcase, size: 22, bold: true, color: c)
          end
        end
        if @hover && @hover.valid?
          view.drawing_color = Sketchup::Color.new(0, 170, 90)
          view.line_width = 2
          view.draw(GL_LINES, GiaoCatNangCao.box_lines(GiaoCatNangCao.draw_data(@hover)[:bb]))
        end
        if (pv = GiaoCatNangCao.prev)
          view.drawing_color = Sketchup::Color.new(230, 30, 60)
          view.line_width = 4
          view.draw(GL_LINES, pv)
        end
      end

      def getExtents
        bb = Geom::BoundingBox.new
        %w[a b].each { |k| GiaoCatNangCao.items(k).each { |it| bb.add(GiaoCatNangCao.draw_data(it)[:bb]) if it.valid? } }
        bb
      end
    end

    def self.items(k)
      @items[k]
    end

    def self.prev
      @prev
    end

    def self.slot_name
      @slot == 'a' ? 'A (vật bị cắt, màu xanh dương)' : 'B (vật dùng để cắt, màu cam)'
    end

    def self.picked(e, shift)
      key = @slot
      pick_item(e, key, key == 'a' && !shift)
      @slot = 'b' if key == 'a' && !@items['a'].empty? && @items['b'].empty? && !shift
      push
    end

    def self.reset_all(text)
      @items = { 'a' => [], 'b' => [] }
      @slot = 'a'
      invalidate
      note(text)
    end

    def self.ensure_tool
      return if @tool && model.tools.respond_to?(:active_tool) && model.tools.active_tool.equal?(@tool)
      @tool = Picker.new
      model.select_tool(@tool)
    end

    # ---------- hộp thoại ----------
    def self.show
      load_opts
      if @dlg && @dlg.visible?
        @dlg.bring_to_front
        ensure_tool
        return
      end
      @dlg = UI::HtmlDialog.new(dialog_title: 'Giao cắt nâng cao', preferences_key: 'PhucGiaoCatNangCao',
                                width: 400, height: 780, style: UI::HtmlDialog::STYLE_DIALOG)
      @dlg.set_file(File.join(__dir__, 'dialog.html'))
      @dlg.add_action_callback('ready') { push }
      @dlg.add_action_callback('slot') { |_, k| @slot = (k == 'b' ? 'b' : 'a'); ensure_tool; invalidate; note(''); }
      @dlg.add_action_callback('clr') { |_, k| clear(k == 'b' ? 'b' : 'a') }
      @dlg.add_action_callback('swap') { swap }
      @dlg.add_action_callback('mode') { |_, m| @mode = m if modes.include?(m); save_opts; @prev = nil; push }
      @dlg.add_action_callback('opt') { |_, j| (@opt.merge!(JSON.parse(j.to_s)) rescue nil); save_opts; push }
      @dlg.add_action_callback('preview') { preview }
      @dlg.add_action_callback('apply') { apply }
      @dlg.set_on_closed { model.select_tool(nil) if @tool && !@busy }
      @dlg.show
      ensure_tool
      push
    end

    # ---------- chạy từng bước (có báo tiến độ) ----------
    def self.js(code)
      @dlg.execute_script(code) if @dlg
    end

    def self.run_steps(title, steps, &done)
      return note('Đang chạy, đợi xong đã.') if @busy
      @busy = true
      n = steps.size
      idx = 0
      js("progStart(#{title.to_json},#{n})")
      finish = lambda do |ok, text|
        @busy = false
        Sketchup.status_text = ''
        @msg = text
        js(ok ? "progDone(#{text.to_json})" : "progFail(#{text.to_json})")
        push
        model.active_view.invalidate
      end
      runner = nil
      runner = lambda do
        label = steps[idx][0]
        js("progStep(#{label.to_json},#{idx + 1},#{n})")
        Sketchup.status_text = "#{title}: #{label} (#{idx + 1}/#{n})"
        PhucBoTool.once(0.05) do
          begin
            r = steps[idx][1].call
            if r == false
              finish.call(false, @stop_msg || 'Đã dừng.')
            else
              idx += 1
              idx < n ? runner.call : finish.call(true, done ? done.call : 'Xong.')
            end
          rescue StandardError => e
            if @op_open
              begin; model.abort_operation; rescue StandardError; end
              @op_open = false
            end
            puts e.backtrace.first(6).join("\n")
            finish.call(false, "Lỗi ở bước “#{label}”: #{e.message}")
          end
        end
      end
      @stop_msg = nil
      runner.call
    end

    def self.need_ab
      if @items['a'].empty? || @items['b'].empty?
        note('Cần chọn cả A và B (bấm vào vật trong khung nhìn).')
        return false
      end
      true
    end

    # ---------- xem trước: đường giao ----------
    def self.preview
      return unless need_ab
      ta = tb = nil
      res = nil
      run_steps('Xem trước', [
        ['Đọc mặt của A và B', -> { ta = tris_of(@items['a']); tb = tris_of(@items['b']) }],
        ['Tìm đường giao (có thể mất vài chục giây với mô hình nặng)', -> { res = Core.pair_segments(ta, tb) }]
      ]) do
        segs, cut = res
        tw = model.edit_transform
        @prev = segs.flat_map { |p, q| [Geom::Point3d.new(*p).transform(tw), Geom::Point3d.new(*q).transform(tw)] }
        if segs.empty?
          'A và B không cắt nhau (hai mặt nằm cùng phẳng thì tool bỏ qua). Kiểm tra A, B có chồng lên nhau không.'
        else
          m = segs.sum { |p, q| Core.len(Core.sub(p, q)) } * 25.4 / 1000.0
          "Có #{segs.size} đoạn giao, dài khoảng #{m.round(2)} m (nét đỏ).#{cut ? ' Đã dừng ở mức tối đa.' : ''}"
        end
      end
    end

    # ---------- chép phẳng ----------
    # Chép vật vào group `dst` (toạ độ ngữ cảnh), nổ hết group/component lồng nhau; chỉ giữ mặt và cạnh.
    def self.flat_into(dst, items)
      items.each do |it|
        if it.is_a?(Sketchup::Face)
          loops = it.loops
          f = dst.add_face(loops.find(&:outer?).vertices.map(&:position))
          next unless f
          f.material = it.material
          f.back_material = it.back_material
          loops.reject(&:outer?).each do |l|
            h = dst.add_face(l.vertices.map(&:position))
            h.erase! if h
          end
        else
          inst = dst.add_instance(it.definition, it.transformation)
          queue = [inst]
          until queue.empty?
            x = queue.shift
            res = x.explode
            queue.concat(res.select { |r| r.is_a?(Sketchup::Group) || r.is_a?(Sketchup::ComponentInstance) })
          end
        end
      end
      junk = dst.to_a.reject { |e| (e.is_a?(Sketchup::Face) || e.is_a?(Sketchup::Edge)) && !e.hidden? }
      dst.erase_entities(junk) unless junk.empty?
    end

    def self.shells_of(faces)
      seen = {}
      out = []
      faces.each do |f|
        next if seen[f.entityID]
        seen[f.entityID] = true
        stack = [f]
        comp = []
        until stack.empty?
          x = stack.pop
          comp << x
          x.edges.each { |e| e.faces.each { |g| (seen[g.entityID] = true; stack << g) unless seen[g.entityID] } }
        end
        tris = []
        comp.each do |c|
          m = c.mesh(0)
          ps = (1..m.count_points).map { |i| pt(m.point_at(i)) }
          m.polygons.each { |poly| tris << poly.map { |i| ps[i.abs - 1] } }
        end
        out << Core.shell(tris)
      end
      out
    end

    def self.face_probe(f)
      m = f.mesh(0)
      poly = m.polygons.first
      return nil unless poly
      ps = poly.map { |i| pt(m.point_at(i.abs)) }
      [ps.map { |p| p[0] }.sum / 3.0, ps.map { |p| p[1] }.sum / 3.0, ps.map { |p| p[2] }.sum / 3.0]
    end

    VS = 0.004 unless defined?(VS) # ô băm đỉnh (inch), dò thêm 26 ô kề

    def self.vkey(p)
      [(p.x / VS).round, (p.y / VS).round, (p.z / VS).round]
    end

    def self.vertex_set(grp)
      h = {}
      (grp.respond_to?(:entities) ? grp.entities : grp).grep(Sketchup::Edge).each { |e| [e.start, e.end].each { |v| h[vkey(v.position)] = true } }
      h
    end

    def self.near?(set, p)
      x, y, z = vkey(p)
      (-1..1).any? { |i| (-1..1).any? { |j| (-1..1).any? { |k| set[[x + i, y + j, z + k]] } } }
    end

    # Mặt của group chia thành (trong, ngoài). Một mảnh là "trong" nếu tia chẵn lẻ nói trong các vỏ,
    # HOẶC mọi cạnh của nó đều là cạnh giao (nằm trên vật kia): mảnh bị vòng giao khép kín bao quanh
    # (lỗ đâm thủng) vẫn nhận ra dù vật kia không kín.
    def self.classify(grp, shells, other_grp)
      vs = vertex_set(other_grp)
      inn = []
      out = []
      (grp.respond_to?(:entities) ? grp.entities : grp).grep(Sketchup::Face).each do |f|
        p = face_probe(f)
        ins = (p && Core.inside_any?(p, shells)) ||
              f.edges.all? { |e| near?(vs, e.start.position) && near?(vs, e.end.position) }
        (ins ? inn : out) << f
      end
      [inn, out]
    end

    def self.drop(grp, faces)
      ents = grp.respond_to?(:entities) ? grp.entities : grp
      ents.erase_entities(faces.select(&:valid?)) unless faces.empty?
      loose = ents.grep(Sketchup::Edge).select { |e| e.valid? && e.faces.empty? }
      ents.erase_entities(loose) unless loose.empty?
    end

    def self.native_cut(grp_a, grp_b)
      ea = grp_a.entities
      id = Geom::Transformation.new
      begin
        ea.intersect_with(false, id, ea, id, true, grp_b.entities.to_a)
      rescue StandardError
        ea.intersect_with(false, id, ea, id, true, grp_b.entities)
      end
    end

    # Chừa khe hở quanh B: dời mỗi đỉnh của B ra ngoài theo pháp tuyến các mặt kề (nối góc kiểu miter:
    # mọi mặt dời đúng d, hộp thẳng hay thanh xiên đều đúng). Chiều "ngoài" xác định bằng tia chẵn lẻ;
    # B hở không xác định được thì giữ chiều pháp tuyến sẵn có (SUY LUẬN). Tấm mỏng một mặt: đỉnh đó không dời.
    def self.offset_clear(grp, mm)
      d = mm / 25.4
      ents = grp.entities
      faces = ents.grep(Sketchup::Face)
      shells = shells_of(faces)
      by_v = {}
      faces.each do |f|
        n = f.normal
        f.vertices.each { |v| (by_v[v.entityID] ||= [v, []])[1] << [n.x.to_f, n.y.to_f, n.z.to_f] }
      end
      vs = []
      vecs = []
      by_v.each_value do |v, ns|
        u = ns.uniq { |n| n.map { |x| x.round(3) } }
        sum = [0, 1, 2].map { |i| u.sum { |n| n[i] } }
        l = Core.len(sum)
        next if l < 1e-6
        m = sum.map { |x| x / l }
        p = pt(v.position)
        e = 0.01
        plus = Core.inside_any?([p[0] + m[0] * e, p[1] + m[1] * e, p[2] + m[2] * e], shells)
        minus = Core.inside_any?([p[0] - m[0] * e, p[1] - m[1] * e, p[2] - m[2] * e], shells)
        m = m.map { |x| -x } if plus && !minus
        k = [u.map { |n| Core.dot(m, n) }.min, 0.35].max
        vs << v
        vecs << Geom::Vector3d.new(m[0] * d / k, m[1] * d / k, m[2] * d / k)
      end
      ents.transform_by_vectors(vs, vecs) unless vs.empty?
    end

    def self.erase_old
      model.active_entities.grep(Sketchup::Group).each do |g|
        g.erase! if g.valid? && g.get_attribute(TAG, 'ketqua')
      end
    end

    def self.titles
      { 'hole' => 'Khoét lỗ + đường giao (A, B giữ nguyên)', 'pierce' => 'B đâm thủng A', 'edges' => 'Đường giao A×B', 'cut' => 'A cắt bởi B', 'inter' => 'Phần giao A∩B',
               'split' => 'A chia theo B' }
    end


    # ---------- kiểu "Khoét lỗ + đường giao": A, B giữ nguyên chỗ, chỉ A có thêm lỗ và đường giao ----------
    def self.corners_world(bb, tr)
      (0..7).map { |i| bb.corner(i).transform(tr) }
    end

    def self.touch?(bb, tr, wb)
      w = Geom::BoundingBox.new
      corners_world(bb, tr).each { |c| w.add(c) }
      !w.intersect(wb).empty?
    end

    # Khoét lỗ vào `ents` (toạ độ riêng của một A, acc = biến đổi từ toạ độ riêng ra ngữ cảnh), rồi đệ quy vào group/component lồng.
    # Trả số mặt đã bỏ. B chỉ được CHÉP (gbm), không sửa.
    def self.hole_in(ents, acc, gbm, wb)
      removed = 0
      tg = ents.add_group
      inst = tg.entities.add_instance(gbm.definition, acc.inverse)
      inst.explode
      tfaces = tg.entities.grep(Sketchup::Face)
      unless tfaces.empty?
        sb = shells_of(tfaces)
        native_cut_ents(ents, tg)
        a_in, = classify(ents, sb, tg)
        removed += a_in.size
        drop_faces_only(ents, a_in)
      end
      tg.erase! if tg.valid?
      ents.to_a.each do |e|
        next unless e.valid? && (e.is_a?(Sketchup::Group) || e.is_a?(Sketchup::ComponentInstance))
        next unless touch?(e.bounds, acc, wb)
        if e.is_a?(Sketchup::Group)
          sub = e.entities
        else
          e.make_unique if e.definition.count_instances > 1 && e.respond_to?(:make_unique)
          sub = e.definition.entities
        end
        removed += hole_in(sub, acc * e.transformation, gbm, wb)
      end
      removed
    end

    # Chỉ bỏ các mặt trong B và những cạnh vừa mất mặt do đó; cạnh/đường có sẵn của A không đụng.
    def self.drop_faces_only(ents, faces)
      fs = faces.select(&:valid?)
      return if fs.empty?
      es = fs.flat_map(&:edges).uniq
      ents.erase_entities(fs)
      loose = es.select { |e| e.valid? && e.faces.empty? }
      ents.erase_entities(loose) unless loose.empty?
    end

    def self.native_cut_ents(ents, tg)
      id = Geom::Transformation.new
      begin
        ents.intersect_with(false, id, ents, id, true, tg.entities.to_a)
      rescue StandardError
        ents.intersect_with(false, id, ents, id, true, tg.entities)
      end
    end

    def self.apply_hole
      a_items = @items['a'].dup
      b_items = @items['b'].dup
      st = { n: 0 }
      @op_open = false
      steps = []
      steps << ['Chép B ra bản tạm (A và B gốc không đụng)', lambda do
        raise 'Kiểu này cần A là group hoặc component (không phải mặt rời).' unless a_items.all? { |i| i.is_a?(Sketchup::Group) || i.is_a?(Sketchup::ComponentInstance) }
        model.start_operation('Khoét lỗ + đường giao', true)
        @op_open = true
        st[:g] = model.active_entities.add_group
        flat_into(st[:g].entities, b_items)
        raise 'B không có mặt nào để khoét.' if st[:g].entities.grep(Sketchup::Face).empty?
        offset_clear(st[:g], @opt['khe'].to_f) if @opt['khe'].to_f > 0
        st[:wb] = Geom::BoundingBox.new
        b_items.each { |i| st[:wb].add(i.bounds) }
        d = @opt['khe'].to_f / 25.4 + 0.01
        st[:wb].add(st[:wb].min.offset(Geom::Vector3d.new(-d, -d, -d)))
        st[:wb].add(st[:wb].max.offset(Geom::Vector3d.new(d, d, d)))
      end]
      a_items.each_with_index do |it, i|
        steps << ["Khoét lỗ vào A #{i + 1}/#{a_items.size} (có thể mất vài chục giây)", lambda do
          ents = it.is_a?(Sketchup::Group) ? it.entities : it.definition.entities
          if it.is_a?(Sketchup::ComponentInstance) && it.definition.count_instances > 1 && it.respond_to?(:make_unique)
            it.make_unique
            ents = it.definition.entities
          end
          st[:n] += hole_in(ents, it.transformation, st[:g], st[:wb])
        end]
      end
      steps << ['Dọn bản tạm', lambda do
        st[:g].erase! if st[:g] && st[:g].valid?
        if st[:n] == 0
          segs, = Core.pair_segments(tris_of(a_items), tris_of(b_items))
          if segs.empty?
            raise 'A và B không có phần chồng nhau: chỉ chạm mặt/mép hoặc cách xa nhau, nên không có gì để khoét. Hãy cho B đâm vào A rồi thử lại. Đã hoàn tác, không đổi gì.'
          end
          raise "A và B có cắt nhau (#{segs.size} đoạn giao) nhưng không có mặt nào của A nằm trọn trong B nên không tạo được lỗ (B chỉ lướt qua mép A?). Thử kiểu “Đường giao” để xem đường giao. Đã hoàn tác, không đổi gì."
        end
        model.commit_operation
        @op_open = false
        @prev = nil
        @draw_cache = {}
      end]
      run_steps(titles['hole'], steps) do
        "Xong: đã khoét lỗ trên A (bỏ #{st[:n]} mặt) và tạo đường giao. A, B vẫn ở đúng chỗ, B không bị sửa. Một bước Ctrl+Z là hoàn tác."
      end
    end

    # ---------- áp dụng ----------
    def self.apply
      return unless need_ab
      mode = @mode
      return apply_hole if mode == 'hole'
      a_items = @items['a'].dup
      b_items = @items['b'].dup
      st = {}
      @op_open = false
      steps = []
      steps << ['Chép A và B ra bản làm việc (vật gốc không đụng)', lambda do
        model.start_operation('Giao cắt nâng cao', true)
        @op_open = true
        erase_old unless @opt['keep_old']
        st[:w] = model.active_entities.add_group
        st[:w].set_attribute(TAG, 'ketqua', true)
        st[:ga] = st[:w].entities.add_group
        st[:gb] = st[:w].entities.add_group
        flat_into(st[:ga].entities, a_items)
        flat_into(st[:gb].entities, b_items)
        offset_clear(st[:gb], @opt['khe'].to_f) if @opt['khe'].to_f > 0 && %w[pierce cut].include?(mode)
        raise 'A không có mặt nào để cắt.' if st[:ga].entities.grep(Sketchup::Face).empty?
        raise 'B không có mặt nào để cắt.' if st[:gb].entities.grep(Sketchup::Face).empty?
      end]
      if mode == 'edges'
        steps << ['Tìm đường giao', lambda do
          segs, = Core.pair_segments(tris_of_group(st[:ga]), tris_of_group(st[:gb]))
          if segs.empty?
            raise 'A và B không có phần chồng nhau: chỉ chạm mặt/mép hoặc cách xa nhau, nên không có đường giao.'
          end
          st[:nseg] = segs.size
          st[:len] = segs.sum { |p, q| Core.len(Core.sub(p, q)) } * 25.4 / 1000.0
          tw = model.edit_transform
          st[:pts] = segs.flat_map { |p, q| [Geom::Point3d.new(*p).transform(tw), Geom::Point3d.new(*q).transform(tw)] }
          g = st[:w].entities.add_group
          segs.each { |p, q| g.entities.add_line(Geom::Point3d.new(*p), Geom::Point3d.new(*q)) }
          st[:ga].erase!
          st[:gb].erase!
        end]
      else
        steps << ['Ghi nhớ hình khối của A và B', lambda do
          st[:sa] = shells_of(st[:ga].entities.grep(Sketchup::Face))
          st[:sb] = shells_of(st[:gb].entities.grep(Sketchup::Face))
        end]
        steps << ['Giao cắt các mặt (SketchUp, có thể mất vài chục giây)', lambda do
          native_cut(st[:ga], st[:gb])
          native_cut(st[:gb], st[:ga])
        end]
        steps << ['Phân loại phần trong/ngoài và dựng kết quả', lambda do
          a_in, a_out = classify(st[:ga], st[:sb], st[:gb])
          case mode
          when 'cut', 'pierce'
            raise 'B không đâm vào A (không có mặt nào của A nằm trong B).' if a_in.empty?
            drop(st[:ga], a_in)
            st[:ga].name = 'A sau khi cắt bỏ phần trong B'
            if @opt['walls']
              b_in, b_out = classify(st[:gb], st[:sa], st[:ga])
              drop(st[:gb], b_out)
              st[:gb].name = 'Thành lỗ (mặt B nằm trong A)'
              st[:gb].erase! if b_in.empty?
            else
              st[:gb].erase!
            end
          when 'inter'
            drop(st[:ga], a_out)
            st[:ga].name = 'Phần của A nằm trong B'
            b_in, b_out = classify(st[:gb], st[:sa], st[:ga])
            drop(st[:gb], b_out)
            st[:gb].name = 'Phần của B nằm trong A'
            raise 'A và B không có phần giao.' if a_in.empty? && b_in.empty?
          when 'split'
            a_in.each { |f| f.set_attribute(TAG, 'in', true) }
            inside = st[:ga].copy
            drop(inside, inside.entities.grep(Sketchup::Face).reject { |f| f.get_attribute(TAG, 'in') })
            drop(st[:ga], a_in)
            st[:ga].name = 'A ngoài B'
            inside.name = 'A trong B'
            st[:gb].erase!
            raise 'A không bị B cắt (không có phần nằm trong B).' if a_in.empty?
          end
        end]
      end
      steps << ['Đặt kết quả', lambda do
        w = st[:w]
        w.name = titles[mode]
        bb = Geom::BoundingBox.new
        (a_items + b_items).each { |i| bb.add(i.bounds) }
        if mode == 'edges'
          nil # đường giao nằm đúng chỗ, A và B gốc giữ nguyên, không ẩn
        elsif @opt['where'] == 'side'
          w.transform!(Geom::Transformation.translation([bb.max.x - w.bounds.min.x + GAP, 0, 0]))
        else
          (a_items + b_items).each { |i| i.respond_to?(:visible=) ? (i.visible = false) : (i.hidden = true) }
        end
        model.commit_operation
        @op_open = false
        @prev = mode == 'edges' ? st[:pts] : nil
        @draw_cache = {}
      end]
      run_steps(titles[mode], steps) do
        if mode == 'edges'
          next "Xong: #{st[:nseg]} đoạn giao, dài khoảng #{st[:len].round(2)} m, nằm đúng chỗ (nét đỏ đậm trong khung nhìn + nhóm “#{titles[mode]}”). A và B giữ nguyên, không ẩn. Ctrl+Z để bỏ."
        end
        where = @opt['where'] == 'side' ? 'đặt kế bên' : 'tại chỗ, A và B gốc đã ẩn'
        "Xong: “#{titles[mode]}” (#{where}). Một bước Ctrl+Z là hoàn tác."
      end
    end

    def self.tris_of_group(g)
      out = []
      g.entities.grep(Sketchup::Face).each do |f|
        m = f.mesh(0)
        ps = (1..m.count_points).map { |i| pt(m.point_at(i)) }
        m.polygons.each { |poly| out << poly.map { |i| ps[i.abs - 1] } }
      end
      out
    end
  end
end
