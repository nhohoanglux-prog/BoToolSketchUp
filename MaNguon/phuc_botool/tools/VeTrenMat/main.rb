# encoding: UTF-8
# @name: Vẽ trên mặt đã chọn
# @group: Mô hình
# @desc: Vẽ chỉ trên mặt đã chọn. Quét cả mặt và nét rồi bấm: nét tự dời lên mặt và chia mặt.
# @version: 1.4.0
# @date: 2026-12-17
# @icon: layers
# @module: PhucBoTool::VeTrenMat
require 'sketchup.rb'

module PhucBoTool
  module VeTrenMat
    MODES = [[:line, 'Nét'], [:rect, 'Chữ nhật'], [:circle, 'Tròn']].freeze unless defined?(MODES)
    CTRL = 17 unless defined?(CTRL)

    class Tool
      def initialize(face)
        @face = face
        @mode = :line
      end

      def activate
        @ip = Sketchup::InputPoint.new
        @start = @cur = nil
        use_face(@face) if @face
        status
      end

      def deactivate(view); view.invalidate; end

      def resume(view); status; view.invalidate; end

      def enableVCB?; true; end

      def use_face(face)
        @plane = face.plane
        @n = face.normal
        # hai trục trên mặt: theo cạnh dài nhất, để chữ nhật thẳng với mép
        e = face.outer_loop.edges.max_by(&:length)
        @u = e.line[1].normalize
        @v = (@n * @u).normalize
        @origin = e.start.position
      end

      def status
        name = MODES.assoc(@mode)[1]
        Sketchup.status_text = if !@plane
                                 'Bấm vào MẶT cần vẽ (mặt trong group thì mở group trước).'
                               else
                                 "#{name}: bấm điểm#{@start ? ' tiếp theo hoặc gõ số rồi Enter' : ' đầu'}. Ctrl: đổi Nét / Chữ nhật / Tròn. Esc: dừng."
                               end
        Sketchup.vcb_label = { line: 'Dài', rect: 'Dài;Rộng', circle: 'Bán kính' }[@mode]
      end

      # điểm dưới con trỏ, LUÔN nằm trên mặt phẳng đã chọn
      def point_at(x, y, view)
        @ip.pick(view, x, y)
        p = @ip.position
        @snap = @ip.valid? && p.distance_to_plane(@plane) < 0.001
        p = Geom.intersect_line_plane(view.pickray(x, y), @plane) unless @snap
        return p unless p && @start && @mode == :line && !@snap
        d = p - @start
        return p if d.length == 0
        [@u, @v].each do |axis| # lệch dưới 3 độ thì bắt song song mép mặt
          c = d.dot(axis)
          return @start.offset(axis, c) if c.abs > d.length * 0.9986
        end
        p
      end

      def onMouseMove(_flags, x, y, view)
        return unless @plane
        @cur = point_at(x, y, view)
        Sketchup.vcb_value = preview_value if @start && @cur
        view.invalidate
      end

      def onLButtonDown(_flags, x, y, view)
        unless @plane
          ph = view.pick_helper
          ph.do_pick(x, y)
          f = ph.picked_face
          if f && VeTrenMat.in_context?(f)
            use_face(f)
          else
            UI.beep
          end
          return status
        end
        p = point_at(x, y, view)
        return unless p
        if !@start
          @start = @first = p
        else
          commit(p)
        end
        status
        view.invalidate
      end

      def rect_points(a, b)
        d = b - a
        du = d.dot(@u)
        dv = d.dot(@v)
        return nil if du.abs < 0.001 || dv.abs < 0.001
        p1 = a.offset(@u, du)
        [a, p1, p1.offset(@v, dv), a.offset(@v, dv)]
      end

      def preview_value
        d = @cur - @start
        return "#{Sketchup.format_length(d.dot(@u).abs)};#{Sketchup.format_length(d.dot(@v).abs)}" if @mode == :rect
        Sketchup.format_length(d.length)
      end

      def commit(p)
        return if @start.distance(p) < 0.001
        model = Sketchup.active_model
        ents = model.active_entities
        case @mode
        when :line
          model.start_operation('Vẽ nét trên mặt', true)
          ents.add_line(@start, p)
          model.commit_operation
          @start = @start != @first && p.distance(@first) < 0.001 ? nil : p # khép kín thì dừng
        when :rect
          pts = rect_points(@start, p)
          return UI.beep unless pts
          model.start_operation('Vẽ chữ nhật trên mặt', true)
          4.times { |i| ents.add_line(pts[i], pts[(i + 1) % 4]) }
          model.commit_operation
          @start = nil
        else
          model.start_operation('Vẽ tròn trên mặt', true)
          edges = ents.add_circle(@start, @n, @start.distance(p), 48)
          edges.first.find_faces if edges && !edges.empty?
          model.commit_operation
          @start = nil
        end
      end

      def onUserText(text, view)
        return unless @start && @cur
        d = @cur - @start
        if @mode == :rect
          a, b = text.split(/[;x]/).map { |s| s.strip.to_l }
          return UI.beep unless a && b
          p = @start.offset(@u, d.dot(@u) < 0 ? -a : a).offset(@v, d.dot(@v) < 0 ? -b : b)
        else
          return UI.beep if d.length == 0
          p = @start.offset(d, text.to_l)
        end
        commit(p)
        status
        view.invalidate
      rescue ArgumentError
        UI.beep
      end

      def switch(mode, view)
        @mode = mode
        @start = nil
        status
        view.invalidate
      end

      def onKeyDown(key, repeat, _flags, view)
        return unless key == CTRL && repeat == 1
        i = MODES.index { |m| m[0] == @mode }
        switch(MODES[(i + 1) % MODES.size][0], view)
      end

      def getMenu(menu)
        MODES.each { |m, name| menu.add_item(name) { switch(m, Sketchup.active_model.active_view) } }
        menu.add_item('Chọn mặt khác') { @plane = @start = nil; status }
      end

      def onCancel(_reason, view)
        return Sketchup.active_model.select_tool(nil) unless @start
        @start = nil
        status
        view.invalidate
      end

      def draw(view)
        return unless @plane && @cur
        view.draw_points([@cur], 10, @snap ? 1 : 2, @snap ? 'green' : 'blue')
        return unless @start
        view.line_width = 2
        view.drawing_color = 'blue'
        case @mode
        when :line then view.draw(GL_LINES, [@start, @cur])
        when :rect
          pts = rect_points(@start, @cur)
          view.draw(GL_LINE_LOOP, pts) if pts
        else
          r = @start.distance(@cur)
          return if r < 0.001
          t = Geom::Transformation.axes(@start, @u, @v, @n)
          pts = (0...48).map do |i|
            a = i * Math::PI / 24
            Geom::Point3d.new(r * Math.cos(a), r * Math.sin(a), 0).transform(t)
          end
          view.draw(GL_LINE_LOOP, pts)
        end
      end

      def getExtents
        bb = Sketchup.active_model.bounds
        bb.add(@cur) if @cur
        bb.add(@start) if @start
        bb
      end
    end

    # mặt có nằm ngay trong ngữ cảnh đang mở không
    def self.in_context?(face)
      path = Sketchup.active_model.active_path
      face.parent == (path ? path.last.definition : Sketchup.active_model)
    end

    GAP = 50 unless defined?(GAP) # mm: hai điểm hoặc đầu nét cách nhau dưới mức này thì dính lại

    # điểm nằm trên đoạn a-b
    def self.on_seg?(p, a, b)
      a.distance(p) + p.distance(b) - a.distance(b) < 0.001
    end

    # đầu nét hụt hoặc lố nét khác dưới GAP thì dính vào nét đó
    def self.snap(segs, tol)
      segs = segs.map(&:dup)
      segs.each do |s|
        2.times do |k|
          p = s[k]
          near = segs.reject { |o| o.equal?(s) }.map do |a, b|
            c = p.project_to_line([a, b])
            on_seg?(c, a, b) ? c : [a, b].min_by { |e| p.distance(e) }
          end
          best = near.min_by { |c| p.distance(c) }
          s[k] = best if best && p.distance(best) < tol
        end
      end
      segs
    end

    # cắt mỗi đoạn tại chỗ nó giao hoặc chạm đoạn khác (add_line không tự cắt chỗ giao)
    def self.cut(segs)
      segs.flat_map do |a, b|
        pts = [a, b]
        segs.each do |c, d|
          [c, d].each { |e| pts << e if on_seg?(e, a, b) }
          p = Geom.intersect_line_line([a, b], [c, d])
          pts << p if p && on_seg?(p, a, b) && on_seg?(p, c, d)
        end
        pts.sort_by { |p| a.distance(p) }.each_cons(2).select { |p, q| p.distance(q) > 0.04 }
      end
    end

    # gộp các điểm sát nhau (3-4 nét gần đồng quy) để không sinh mặt vụn
    def self.weld(pieces, tol)
      pts = []
      near = ->(p) { pts.find { |q| q.distance(p) < tol } || (pts << p).last }
      out = pieces.map { |a, b| [near.call(a), near.call(b)] }
      out.reject { |a, b| a.equal?(b) }.uniq { |a, b| [a.object_id, b.object_id].sort }
    end

    # mọi ô kín tạo bởi các đoạn: đi vòng theo cạnh, xy đổi điểm 3D ra [x, y] trên mặt
    def self.loops(pieces, xy)
      nb = {}.compare_by_identity
      pieces.each do |a, b|
        (nb[a] ||= []) << b
        (nb[b] ||= []) << a
      end
      while (tip = nb.keys.find { |p| nb[p].size < 2 }) # bỏ đuôi nét thừa
        nb.delete(tip).each { |q| nb[q].delete_if { |r| r.equal?(tip) } if nb[q] }
      end
      ang = ->(a, b) { pa = xy.call(a); pb = xy.call(b); Math.atan2(pb[1] - pa[1], pb[0] - pa[0]) }
      used = {}
      found = []
      nb.each do |start, list|
        list.each do |second|
          a, b = start, second
          ring = []
          until used[[a.object_id, b.object_id]]
            used[[a.object_id, b.object_id]] = true
            ring << a
            back = ang.call(b, a)
            c = nb[b].min_by { |w| w.equal?(a) ? 7.0 : (back - ang.call(b, w)) % (2 * Math::PI) }
            a, b = b, c
          end
          found.concat(simple(ring))
        end
      end
      area = lambda do |r|
        r.each_with_index.sum { |p, i| m = xy.call(p); n = xy.call(r[(i + 1) % r.size]); m[0] * n[1] - n[0] * m[1] } / 2.0
      end
      found.select { |r| r.size > 2 && area.call(r) > 0.01 }.sort_by { |r| -area.call(r) } # ô lớn trước
    end

    # tách vòng đi qua một đỉnh hai lần thành các vòng đơn
    def self.simple(ring)
      stack = []
      out = []
      ring.each do |p|
        i = stack.index { |q| q.equal?(p) }
        if i
          out << stack[i..-1]
          stack = stack[0..i]
        else
          stack << p
        end
      end
      out << stack
    end

    # dựng lại mọi nét đang quét trên mặt phẳng của mặt lớn nhất, trong group mới; hình cũ được ẩn
    def self.drape(model, faces, edges, by_view)
      big = faces.max_by(&:area)
      plane = big.plane
      cam = model.active_view.camera
      move = lambda do |p|
        next p.project_to_plane(plane) unless by_view && p.distance_to_plane(plane) > 0.001
        ray = cam.perspective? ? [cam.eye, p - cam.eye] : [p, cam.direction]
        Geom.intersect_line_plane(ray, plane)
      end
      segs = edges.map { |e| [move.call(e.start.position), move.call(e.end.position)] }
      segs = segs.select { |a, b| a && b && a.distance(b) > 0.04 }
      pieces = weld(cut(snap(segs, GAP.mm)), GAP.mm)
      pieces = weld(cut(pieces), GAP.mm) # gộp điểm có thể làm nét cắt nhau lại: cắt thêm lượt nữa
      model.start_operation('Dán nét lên mặt', true)
      group = model.active_entities.add_group
      back = group.transformation.inverse
      new_edges = pieces.map { |a, b| group.entities.add_line(a.transform(back), b.transform(back)) }.compact
      ux, uy = big.normal.axes
      xy = ->(p) { [p.to_a.zip(ux.to_a).sum { |m, n| m * n }, p.to_a.zip(uy.to_a).sum { |m, n| m * n }] }
      bad = 0
      loops(pieces, xy).each do |ring|
        begin
          group.entities.add_face(ring.map { |p| p.transform(back) })
        rescue ArgumentError
          bad += 1
        end
      end
      made = group.entities.grep(Sketchup::Face)
      up = big.normal.transform(back)
      made.each do |f|
        f.reverse! if f.normal.dot(up) < 0
        f.material = big.material
        f.back_material = big.back_material
      end
      (faces + edges).each { |e| e.hidden = true if e.valid? } # ẩn hình cũ, không xoá
      model.commit_operation
      [made.size, bad]
    end

    def self.show
      model = Sketchup.active_model
      faces = model.selection.grep(Sketchup::Face)
      picked = model.selection.grep(Sketchup::Edge)
      # một mặt + mép của chính nó thì vẫn là vẽ; có nét rời hoặc từ 2 mặt trở lên thì dời + chia
      if !faces.empty? && (faces.size > 1 || picked.any? { |e| e.faces.empty? })
        edges = (picked + faces.flat_map(&:edges)).uniq
        a = UI.messagebox("Gom #{edges.size} nét đang quét lên mặt lớn nhất và chia mặt?\n\n" \
                          "Có: dời thẳng góc với mặt\nKhông: dời theo hướng đang nhìn (giữ đúng hình trên màn hình)\n" \
                          'Hủy: không làm gì', MB_YESNOCANCEL)
        return if a == IDCANCEL
        n, bad = drape(model, faces, edges, a == IDNO)
        model.selection.clear
        return UI.messagebox("Đã tạo group mới có #{n} mặt đã chia. Nét và mặt cũ được ẩn (Ctrl+Z để hoàn tác)." + (bad > 0 ? "\n#{bad} ô không tạo được, hãy chụp màn hình gửi lại." : ''))
      end
      face = faces.size == 1 && in_context?(faces[0]) ? faces[0] : nil
      model.selection.clear
      model.select_tool(Tool.new(face))
      Sketchup.focus if Sketchup.respond_to?(:focus)
    end
  end
end
