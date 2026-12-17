# encoding: UTF-8
# @name: Vẽ trên mặt đã chọn
# @group: Mô hình
# @desc: Chọn một mặt, vẽ nét, chữ nhật, tròn chỉ trên mặt phẳng đó, không bắt nhầm hình phía dưới.
# @version: 1.0.0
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

    def self.show
      model = Sketchup.active_model
      faces = model.selection.grep(Sketchup::Face)
      face = faces.size == 1 && in_context?(faces[0]) ? faces[0] : nil
      model.selection.clear
      model.select_tool(Tool.new(face))
      Sketchup.focus if Sketchup.respond_to?(:focus)
    end
  end
end
